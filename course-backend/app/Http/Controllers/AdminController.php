<?php

namespace App\Http\Controllers;

use App\Models\Course;
use App\Models\CourseCategory;
use App\Models\CourseEnrollment;
use App\Models\Lesson;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;
use Illuminate\View\View;
use Laravel\Socialite\Facades\Socialite;

class AdminController extends Controller
{
    public function loginForm(Request $request)
    {
        if ($request->session()->get('admin_authenticated')) {
            return redirect()->route('admin.dashboard');
        }

        return view('admin.login');
    }

    public function login(Request $request)
    {
        $credentials = $request->validate([
            'email' => ['required', 'email'],
            'password' => ['required', 'string'],
        ]);

        $email = env('ADMIN_EMAIL', 'admin@learnify.com');
        $password = env('ADMIN_PASSWORD', 'admin123');
        if ($credentials['email'] === $email && $credentials['password'] === $password) {
            $request->session()->put('admin_authenticated', true);
            $request->session()->put('admin_role', 'super_admin');
            $request->session()->put('admin_name', 'Super Admin');
            $request->session()->save();

            return redirect()->route('admin.dashboard');
        }

        $teacher = User::where('email', $credentials['email'])->where('role', 'instructor')->first();
        if (! $teacher || ! Hash::check($credentials['password'], $teacher->password) || ! $teacher->active) {
            return back()->withErrors(['email' => 'Email or password is incorrect.'])->withInput();
        }

        $request->session()->put('admin_authenticated', true);
        $request->session()->put('admin_role', 'instructor');
        $request->session()->put('admin_user_id', $teacher->id);
        $request->session()->put('admin_name', $teacher->name);
        $request->session()->save();

        return redirect()->route('admin.teacher.dashboard');
    }

    public function logout(Request $request)
    {
        $request->session()->forget(['admin_authenticated', 'admin_name', 'admin_role', 'admin_user_id']);

        return redirect()->route('admin.login');
    }

    public function dashboard(Request $request)
    {
        if ($this->courseManagerRole($request) === 'instructor') {
            return redirect()->route('admin.teacher.dashboard');
        }
        abort_unless($this->courseManagerRole($request) === 'super_admin', 403);

        $courses = Course::withCount('lessons')->withCount('enrollments')->latest()->get();
        $stats = [
            'courses' => $courses->count(),
            'students' => CourseEnrollment::distinct('student_uid')->count('student_uid'),
            'revenue' => CourseEnrollment::sum('amount'),
            'lessons' => Lesson::count(),
            'users' => User::count(),
            'orders' => CourseEnrollment::count(),
        ];
        $recentEnrollments = CourseEnrollment::with('course')->latest()->limit(8)->get();

        return view('admin.dashboard', compact('courses', 'stats', 'recentEnrollments'));
    }

    public function courses(Request $request)
    {
        $query = Course::with('category')->withCount(['lessons', 'enrollments'])->latest();
        $role = $this->courseManagerRole($request);
        if ($role === 'instructor') {
            $query->where('owner_id', $this->currentInstructor($request)->id);
        }
        $categories = CourseCategory::orderBy('name')->get();
        if ($request->routeIs('mobile.*')) {
            return response()->json(['role' => $role, 'data' => $query->get(), 'categories' => $categories]);
        }
        $courses = $query->paginate(12);
        $teachers = User::where('role', 'instructor')->orderBy('name')
            ->get(['id', 'name', 'active', 'firebase_uid'])->keyBy('id');

        return view('admin.courses', compact('courses', 'categories', 'teachers'));
    }

    public function publishedCatalog(Request $request): View|JsonResponse
    {
        $courses = Course::select(['id', 'category_id', 'title', 'instructor', 'price', 'thumbnail_url'])
            ->with('category:id,name')->withCount('lessons')
            ->where('status', 'published')->latest('id')
            ->paginate(20);
        if ($request->routeIs('mobile.*')) {
            return response()->json($courses);
        }

        return view('admin.published_catalog', compact('courses'));
    }

    public function storeCourse(Request $request): RedirectResponse|JsonResponse
    {
        $data = $request->validate($this->courseRules() + [
            'lesson_title' => ['nullable', 'string', 'max:180'],
            'video_file' => $this->videoFileRules(),
        ]);
        $data += $this->courseManagerRole($request) === 'instructor'
            ? ['owner_id' => $this->currentInstructor($request)->id]
            : $this->courseOwnerData($request);
        $data['slug'] = Str::slug($data['title']).'-'.Str::lower(Str::random(5));
        $data['recommended'] = $request->boolean('recommended');
        $data['rating'] = $data['rating'] ?? 0;
        $course = new Course;
        $this->saveCourse($request, $course, $data);
        if ($request->routeIs('mobile.*')) {
            return response()->json(['id' => $course->id], 201);
        }

        $lessonRoute = $request->routeIs('admin.teacher.courses.store')
            ? 'admin.teacher.courses.lessons'
            : 'admin.courses.lessons';

        return redirect()->route($lessonRoute, $course)->with('success', 'Course created successfully.');
    }

    public function updateCourse(Request $request, Course $course): RedirectResponse|JsonResponse
    {
        $this->authorizeCourse($request, $course);
        $data = $request->validate($this->courseRules($course));
        $data += $this->courseOwnerData($request);
        $data['recommended'] = $this->courseManagerRole($request) === 'super_admin'
            && (! $request->routeIs('mobile.*') || $request->has('recommended'))
            ? $request->boolean('recommended')
            : $course->recommended;
        $data['rating'] = $data['rating'] ?? $course->rating;
        $this->saveCourse($request, $course, $data);
        if ($request->routeIs('mobile.*')) {
            return response()->json(['id' => $course->id]);
        }

        return back()->with('success', 'Course updated successfully.');
    }

    public function updateCourseStatus(Request $request, Course $course): RedirectResponse|JsonResponse
    {
        $this->authorizeCourse($request, $course);
        $course->update($request->validate(['status' => ['required', 'in:draft,published']]));
        if ($request->routeIs('mobile.*')) {
            return response()->json(['status' => $course->status]);
        }

        return back()->with('success', $course->status === 'published' ? 'Course is public.' : 'Course moved to draft.');
    }

    private function courseRules(?Course $course = null): array
    {
        return [
            'title' => ['required', 'string', 'max:180'],
            'category_id' => ['nullable', 'exists:course_categories,id'],
            'instructor' => ['required', 'string', 'max:120'],
            'description' => ['nullable', 'string'],
            'thumbnail_url' => $this->mediaUrlRules('thumbnail_url', $course?->thumbnail_url),
            'thumbnail_file' => ['nullable', 'image', 'max:5120'],
            'level' => ['required', 'string', 'max:40'],
            'price' => ['required', 'numeric', 'between:0,99999999.99'],
            'rating' => ['nullable', 'numeric', 'between:0,5'],
            'status' => ['required', 'in:draft,published'],
            'recommended' => ['nullable', 'boolean'],
        ];
    }

    private function saveCourse(Request $request, Course $course, array $data): void
    {
        $uploaded = [];

        try {
            if ($request->hasFile('thumbnail_file')) {
                $path = $this->storeMedia($request, 'thumbnail_file', 'course-thumbnails');
                $uploaded[] = $path;
                $data['thumbnail_url'] = '/storage/'.$path;
            }
            $video = null;
            if (! $course->exists && $request->hasFile('video_file')) {
                $video = $this->storeMedia($request, 'video_file', 'lesson-videos');
                $uploaded[] = $video;
            }
            $lessonTitle = $data['lesson_title'] ?? 'Introduction';
            unset($data['thumbnail_file'], $data['video_file'], $data['lesson_title']);

            DB::transaction(function () use ($course, $data, $video, $lessonTitle) {
                $course->fill($data)->save();
                if ($video !== null) {
                    $course->lessons()->create([
                        'title' => $lessonTitle,
                        'video_path' => $video,
                        'video_url' => '/storage/'.$video,
                    ]);
                }
            });
        } catch (\Throwable $exception) {
            Storage::disk('public')->delete($uploaded);

            throw $exception;
        }
    }

    private function mediaUrlRules(string $field, ?string $existing = null): array
    {
        return ['nullable', 'string', 'max:255', Rule::when(
            fn ($input) => ! str_starts_with($existing ?? '', '/storage/')
                || $input->{$field} !== $existing,
            'url:http,https',
        )];
    }

    private function videoFileRules(): array
    {
        return ['nullable', 'file', 'mimetypes:video/mp4,video/webm,video/quicktime', 'max:102400'];
    }

    private function storeMedia(Request $request, string $field, string $directory): string
    {
        $path = $request->file($field)->store($directory, 'public');
        if ($path === false) {
            throw ValidationException::withMessages([$field => 'The upload could not be saved. Please try again.']);
        }

        return $path;
    }

    private function authorizeCourse(Request $request, Course $course): void
    {
        if ($this->courseManagerRole($request) === 'super_admin') {
            return;
        }

        abort_unless((int) $course->owner_id === $this->currentInstructor($request)->id, 403);
    }

    public function updateCourseTeacher(Request $request, Course $course)
    {
        $course->update($this->courseOwnerData($request, required: true));

        return back()->with('success', 'Course teacher saved.');
    }

    private function courseOwnerData(Request $request, bool $required = false): array
    {
        if (! $required && ! $request->exists('owner_id')) {
            return [];
        }

        abort_unless($this->courseManagerRole($request) === 'super_admin', 403);

        return $request->validate([
            'owner_id' => ['present', 'nullable', 'integer', Rule::exists('users', 'id')->where('role', 'instructor')],
        ]);
    }

    public function destroyCourse(Request $request, Course $course)
    {
        $this->authorizeCourse($request, $course);
        $course->delete();

        return back()->with('success', 'Course deleted successfully.');
    }

    public function lessons(Request $request, Course $course)
    {
        $this->authorizeCourse($request, $course);
        $course->load(['lessons', 'category']);
        if ($request->routeIs('mobile.*')) {
            return response()->json(['data' => $course->lessons]);
        }

        return view('admin.lessons', compact('course'));
    }

    public function editLesson(Request $request, Lesson $lesson): View
    {
        $course = $lesson->course;
        $this->authorizeCourse($request, $course);

        return view('admin.edit_lesson', compact('lesson', 'course'));
    }

    public function storeLesson(Request $request, Course $course)
    {
        $this->authorizeCourse($request, $course);
        $data = $request->validate([
            'title' => ['required', 'string', 'max:180'],
            'duration' => ['nullable', 'string', 'max:20'],
            'description' => ['nullable', 'string', 'max:2000'],
            'video_url' => $this->mediaUrlRules('video_url'),
            'thumbnail_url' => $this->mediaUrlRules('thumbnail_url'),
            'thumbnail_file' => ['nullable', 'image', 'max:5120'],
            'video_file' => $this->videoFileRules(),
            'is_preview' => ['nullable', 'boolean'],
        ]);

        if ($request->hasFile('thumbnail_file')) {
            $data['thumbnail_url'] = '/storage/'.$this->storeMedia($request, 'thumbnail_file', 'lesson-thumbnails');
        }
        if ($request->hasFile('video_file')) {
            $data['video_path'] = $this->storeMedia($request, 'video_file', 'lesson-videos');
            $data['video_url'] = '/storage/'.$data['video_path'];
        }

        $data['course_id'] = $course->id;
        $data['position'] = ((int) $course->lessons()->max('position')) + 1;
        $data['is_preview'] = $request->boolean('is_preview');
        unset($data['thumbnail_file'], $data['video_file']);
        $lesson = Lesson::create($data);
        if ($request->routeIs('mobile.*')) {
            return response()->json(['id' => $lesson->id], 201);
        }

        return back()->with('success', 'Lesson added successfully.');
    }

    public function updateLesson(Request $request, Lesson $lesson)
    {
        $this->authorizeCourse($request, $lesson->course);
        $data = $request->validate([
            'title' => ['required', 'string', 'max:180'],
            'duration' => ['nullable', 'string', 'max:20'],
            'description' => ['nullable', 'string', 'max:2000'],
            'video_url' => $this->mediaUrlRules('video_url', $lesson->video_url),
            'thumbnail_url' => $this->mediaUrlRules('thumbnail_url', $lesson->thumbnail_url),
            'thumbnail_file' => ['nullable', 'image', 'max:5120'],
            'video_file' => $this->videoFileRules(),
            'is_preview' => ['nullable', 'boolean'],
        ]);

        if ($request->hasFile('thumbnail_file')) {
            $data['thumbnail_url'] = '/storage/'.$this->storeMedia($request, 'thumbnail_file', 'lesson-thumbnails');
        }
        if ($request->hasFile('video_file')) {
            $data['video_path'] = $this->storeMedia($request, 'video_file', 'lesson-videos');
            $data['video_url'] = '/storage/'.$data['video_path'];
        } elseif (array_key_exists('video_url', $data) && $data['video_url'] !== $lesson->video_url) {
            $data['video_path'] = null;
        }

        $data['is_preview'] = $request->boolean('is_preview');
        unset($data['thumbnail_file'], $data['video_file']);
        $lesson->update($data);
        if ($request->routeIs('mobile.*')) {
            return response()->json(['id' => $lesson->id]);
        }

        return back()->with('success', 'Lesson updated successfully.');
    }

    public function destroyLesson(Request $request, Lesson $lesson)
    {
        $this->authorizeCourse($request, $lesson->course);
        $lesson->delete();

        return back()->with('success', 'Lesson deleted successfully.');
    }

    public function categories()
    {
        $categories = CourseCategory::withCount('courses')->orderBy('name')->paginate(20);

        return view('admin.categories', compact('categories'));
    }

    public function storeCategory(Request $request)
    {
        $data = $request->validate([
            'name' => ['required', 'string', 'max:80', 'unique:course_categories,name'],
            'icon' => ['nullable', 'string', 'max:80'],
        ]);
        $data['slug'] = Str::slug($data['name']);
        CourseCategory::create($data);

        return back()->with('success', 'Category created successfully.');
    }

    public function updateCategory(Request $request, CourseCategory $category)
    {
        $data = $request->validate([
            'name' => ['required', 'string', 'max:80', 'unique:course_categories,name,'.$category->id],
            'icon' => ['nullable', 'string', 'max:80'],
        ]);
        $data['slug'] = Str::slug($data['name']);
        $category->update($data);

        return back()->with('success', 'Category updated successfully.');
    }

    public function destroyCategory(CourseCategory $category)
    {
        $category->delete();

        return back()->with('success', 'Category deleted successfully.');
    }

    public function teachers(Request $request): View|JsonResponse
    {
        $filters = $request->validate(['search' => ['nullable', 'string', 'max:128']]);
        $query = User::where('role', 'instructor')->latest('id');
        if (! empty($filters['search'])) {
            $search = '%'.$filters['search'].'%';
            $query->where(fn ($match) => $match->whereLike('name', $search)->orWhereLike('email', $search));
        }
        $teachers = $query->paginate(20, ['id', 'name', 'email', 'active', 'firebase_uid', 'created_at'])
            ->withQueryString();
        if ($request->routeIs('mobile.*')) {
            return response()->json($teachers);
        }

        return view('admin.teachers', compact('teachers'));
    }

    public function storeTeacher(Request $request): RedirectResponse|JsonResponse
    {
        $data = $request->validate([
            'name' => ['required', 'string', 'max:120'],
            'email' => ['required', 'email', 'unique:users,email'],
            'password' => ['required', 'string', 'min:6'],
            'active' => ['nullable', 'boolean'],
        ]);
        $teacher = User::create([
            'name' => $data['name'],
            'email' => $data['email'],
            'password' => Hash::make($data['password']),
            'role' => 'instructor',
            'active' => $request->boolean('active'),
        ]);

        if ($request->routeIs('mobile.*')) {
            return response()->json(['id' => $teacher->id], 201);
        }

        return back()->with('success', 'Teacher account created successfully.');
    }

    public function updateTeacher(Request $request, User $teacher): RedirectResponse|JsonResponse
    {
        abort_unless($teacher->role === 'instructor', 404);
        $data = $request->validate([
            'name' => ['required', 'string', 'max:120'],
            'email' => ['required', 'email', 'max:255', Rule::unique('users')->ignore($teacher)],
            'password' => ['nullable', 'string', 'min:6'],
            'active' => ['required', 'boolean'],
        ]);
        if (empty($data['password'])) {
            unset($data['password']);
        }
        $teacher->update($data);
        if ($request->routeIs('mobile.*')) {
            return response()->json(['id' => $teacher->id]);
        }

        return back()->with('success', 'Teacher account updated.');
    }

    public function destroyTeacher(User $teacher)
    {
        if ($teacher->role !== 'instructor') {
            abort(404);
        }
        $teacher->delete();

        return back()->with('success', 'Teacher account deleted successfully.');
    }

    public function updateTeacherChat(Request $request, User $teacher)
    {
        abort_unless($request->session()->get('admin_role') === 'super_admin', 403);
        abort_unless($teacher->role === 'instructor', 404);

        $data = $request->validate([
            'firebase_uid' => ['present', 'nullable', 'string', 'max:128', 'regex:/\A[^\/\s]+\z/', Rule::unique('users')->ignore($teacher)],
        ]);

        $teacher->firebase_uid = $data['firebase_uid'];
        $teacher->save();

        return back()->with('success', 'Teacher chat account saved.');
    }

    public function teacherDashboard(Request $request)
    {
        $ownerId = $this->currentInstructor($request)->id;
        $courses = Course::withCount(['lessons', 'enrollments'])->where('owner_id', $ownerId)->latest()->get();
        $stats = [
            'courses' => $courses->count(),
            'students' => CourseEnrollment::whereIn('course_id', $courses->pluck('id'))->distinct('student_uid')->count('student_uid'),
            'revenue' => CourseEnrollment::whereIn('course_id', $courses->pluck('id'))->sum('amount'),
            'lessons' => Lesson::whereIn('course_id', $courses->pluck('id'))->count(),
        ];

        return view('admin.teacher_dashboard', compact('courses', 'stats'));
    }

    public function teacherCourses(Request $request)
    {
        $ownerId = $this->currentInstructor($request)->id;
        $courses = Course::with(['category'])->withCount(['lessons', 'enrollments'])->where('owner_id', $ownerId)->latest()->paginate(12);
        $categories = CourseCategory::orderBy('name')->get();
        $teachers = collect();

        return view('admin.courses', compact('courses', 'categories', 'teachers'));
    }

    public function storeTeacherCourse(Request $request): RedirectResponse
    {
        $this->currentInstructor($request);

        return $this->storeCourse($request);
    }

    private function currentInstructor(Request $request): User
    {
        abort_unless($this->courseManagerRole($request) === 'instructor', 403);

        $ownerId = $request->attributes->get('course_manager_user_id') ?? $request->session()->get('admin_user_id');
        $teacher = User::where('role', 'instructor')->where('active', true)
            ->find($ownerId);
        abort_unless($teacher, 403);

        return $teacher;
    }

    private function courseManagerRole(Request $request): ?string
    {
        return $request->attributes->get('course_manager_role') ?? $request->session()->get('admin_role');
    }

    public function redirectToGoogle()
    {
        if (! config('services.google.client_id') || ! config('services.google.client_secret')) {
            return back()->withErrors(['email' => 'Google OAuth chưa được cấu hình. Vui lòng thêm GOOGLE_CLIENT_ID và GOOGLE_CLIENT_SECRET.']);
        }

        return Socialite::driver('google')->redirect();
    }

    public function handleGoogleCallback(Request $request)
    {
        try {
            $google = Socialite::driver('google')->user();
        } catch (\Throwable $e) {
            return redirect()->route('admin.login')->withErrors(['email' => 'Không thể đăng nhập bằng Google.']);
        }

        $email = strtolower(trim((string) $google->getEmail()));
        if ($email === '') {
            return redirect()->route('admin.login')->withErrors(['email' => 'Tài khoản Google không cung cấp email.']);
        }

        $superAdminEmail = strtolower(trim((string) env('ADMIN_EMAIL', 'admin@learnify.com')));
        if ($email === $superAdminEmail) {
            $request->session()->put('admin_authenticated', true);
            $request->session()->put('admin_role', 'super_admin');
            $request->session()->put('admin_name', 'Super Admin');
            $request->session()->save();

            return redirect()->route('admin.dashboard');
        }

        $teacher = User::whereRaw('LOWER(email) = ?', [$email])
            ->where('role', 'instructor')
            ->where('active', true)
            ->first();

        if (! $teacher) {
            return redirect()->route('admin.login')->withErrors(['email' => 'Tài khoản Google này không có quyền Teacher.']);
        }

        $teacher->google_id = $google->getId();
        if ($google->getAvatar()) {
            $teacher->avatar_url = $google->getAvatar();
        }
        $teacher->save();

        $request->session()->put('admin_authenticated', true);
        $request->session()->put('admin_role', 'instructor');
        $request->session()->put('admin_user_id', $teacher->id);
        $request->session()->put('admin_name', $teacher->name);
        $request->session()->save();

        return redirect()->route('admin.teacher.dashboard');
    }
}

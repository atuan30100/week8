<?php

namespace App\Http\Controllers;

use App\Models\Course;
use App\Models\CourseCategory;
use App\Models\Lesson;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\BinaryFileResponse;

class CatalogController extends Controller
{
    public const THUMBNAIL_DIRECTORIES = 'course-thumbnails|lesson-thumbnails';

    public const THUMBNAIL_FILENAME = '[a-zA-Z0-9_-]+\.(?i:jpe?g|png|webp|gif|bmp|avif)';

    public function categories(): JsonResponse
    {
        $categories = CourseCategory::orderBy('name')->get(['id', 'name', 'slug', 'icon']);

        return response()->json(['data' => $categories]);
    }

    public function index(): JsonResponse
    {
        $courses = Course::with(['category', 'lessons', 'owner:id,role,active,firebase_uid'])
            ->where('status', 'published')
            ->latest()
            ->get();

        return response()->json(['data' => $courses->map(fn (Course $course) => $this->courseData($course))]);
    }

    public function show(Course $course): JsonResponse
    {
        if ($course->status !== 'published') {
            abort(404);
        }

        $data = $this->courseData($course->load(['category', 'lessons', 'owner:id,role,active,firebase_uid']));

        return response()->json(['course' => $data, 'lessons' => $data['lessons']]);
    }

    public function thumbnail(string $directory, string $file): BinaryFileResponse
    {
        $path = Storage::disk('public')->path($directory.'/'.$file);
        abort_unless(is_file($path), 404);

        return response()->file($path);
    }

    private function courseData(Course $course): array
    {
        $owner = $course->owner;

        return [
            ...$course->makeHidden('owner')->toArray(),
            'thumbnail_url' => $this->thumbnailUrl($course->thumbnail_url),
            'lessons' => $course->lessons->map(fn (Lesson $lesson) => [
                ...$lesson->toArray(),
                'thumbnail_url' => $this->thumbnailUrl($lesson->thumbnail_url),
                'video_url' => $this->mediaUrl($lesson->video_url),
            ]),
            'instructor_chat_uid' => $owner?->role === 'instructor' && $owner->active
                ? $owner->firebase_uid
                : null,
        ];
    }

    private function mediaUrl(?string $value): ?string
    {
        return str_starts_with($value ?? '', '/storage/') ? url($value) : $value;
    }

    private function thumbnailUrl(?string $value): ?string
    {
        $pattern = '#\A/storage/('.self::THUMBNAIL_DIRECTORIES.')/('.self::THUMBNAIL_FILENAME.')\z#';
        if (preg_match($pattern, $value ?? '', $match) === 1) {
            return route('catalog.thumbnail', ['directory' => $match[1], 'file' => $match[2]]);
        }

        return $this->mediaUrl($value);
    }
}

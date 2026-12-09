<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Course;
use Illuminate\Http\Request;

class CourseController extends Controller
{
    public function index(Request $request)
    {
        $courses = Course::query()->with('instructor:id,name')
            ->when($request->query('category'), fn ($query, $category) => $query->where('category', $category))
            ->when($request->query('search'), fn ($query, $search) => $query->where('title', 'like', "%{$search}%"))
            ->latest()->paginate(12);
        return response()->json($courses);
    }

    public function show(Course $course)
    {
        return response()->json($course->load(['instructor:id,name', 'lessons']));
    }

    public function store(Request $request)
    {
        $data = $request->validate([
            'title' => 'required|string|max:160',
            'category' => 'required|string|max:120',
            'description' => 'required|string',
            'image_url' => 'nullable|url',
            'price' => 'required|numeric|min:0',
            'level' => 'required|string|max:40',
        ]);

        $course = $request->user()->instructorCourses()->create($data);
        return response()->json($course->load('lessons'), 201);
    }

    public function update(Request $request, Course $course)
    {
        abort_unless($course->instructor_id === $request->user()->id, 403);

        $data = $request->validate([
            'title' => 'sometimes|required|string|max:160',
            'category' => 'sometimes|required|string|max:120',
            'description' => 'sometimes|required|string',
            'image_url' => 'nullable|url',
            'price' => 'sometimes|required|numeric|min:0',
            'level' => 'sometimes|required|string|max:40',
            'published_at' => 'nullable|date',
        ]);

        $course->update($data);
        return response()->json($course->load('lessons'));
    }

    public function destroy(Request $request, Course $course)
    {
        abort_unless($course->instructor_id === $request->user()->id, 403);
        $course->delete();
        return response()->json(['message' => 'Course deleted']);
    }

    public function instructorIndex(Request $request)
    {
        return response()->json($request->user()->instructorCourses()->withCount('students')->latest()->paginate(12));
    }

    public function storeLesson(Request $request, Course $course)
    {
        abort_unless($course->instructor_id === $request->user()->id, 403);
        $data = $request->validate([
            'title' => 'required|string|max:160',
            'video_url' => 'nullable|url',
            'thumbnail_url' => 'nullable|url',
            'description' => 'nullable|string',
            'duration_seconds' => 'required|integer|min:1',
            'position' => 'nullable|integer|min:1',
            'is_preview' => 'nullable|boolean',
        ]);
        $data['position'] = $data['position'] ?? ($course->lessons()->max('position') + 1);
        $lesson = $course->lessons()->create($data);
        return response()->json($lesson, 201);
    }
}

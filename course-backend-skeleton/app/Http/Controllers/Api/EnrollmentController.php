<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Course;
use Illuminate\Http\Request;

class EnrollmentController extends Controller
{
    public function index(Request $request) { return response()->json($request->user()->courses()->with('instructor:id,name')->paginate(12)); }

    public function store(Request $request, Course $course)
    {
        // Replace this development enrollment with a verified payment webhook before production.
        $request->user()->courses()->syncWithoutDetaching([$course->id => ['enrolled_at' => now(), 'progress' => 0]]);
        return response()->json(['message' => 'Enrollment created', 'course_id' => $course->id], 201);
    }
}

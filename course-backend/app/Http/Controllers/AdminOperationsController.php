<?php

namespace App\Http\Controllers;

use App\Models\Course;
use App\Models\CourseEnrollment;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\View\View;

class AdminOperationsController extends Controller
{
    public function orders(Request $request): View|JsonResponse
    {
        $filters = $request->validate([
            'search' => ['nullable', 'string', 'max:128'],
            'course_id' => ['nullable', 'integer'],
            'status' => ['nullable', 'string', 'max:30'],
        ]);
        $query = CourseEnrollment::with(['course:id,title', 'student:firebase_uid,name'])->latest('id');
        if (! empty($filters['search'])) {
            $search = '%'.$filters['search'].'%';
            $query->where(function ($match) use ($search) {
                $match->whereLike('student_name', $search)
                    ->orWhereLike('student_uid', $search)
                    ->orWhereHas('course', fn ($course) => $course->whereLike('title', $search))
                    ->orWhereHas('student', fn ($student) => $student->whereLike('name', $search));
            });
        }
        if (isset($filters['course_id'])) {
            $query->where('course_id', $filters['course_id']);
        }
        if (isset($filters['status'])) {
            $query->where('status', $filters['status']);
        }

        $orders = $query->paginate(20)->withQueryString();
        if ($request->routeIs('mobile.*')) {
            return response()->json($orders);
        }
        $courses = Course::orderBy('title')->get(['id', 'title']);
        $statuses = CourseEnrollment::query()->distinct()->orderBy('status')->pluck('status');

        return view('admin.enrollments', compact('orders', 'courses', 'statuses'));
    }

    public function order(CourseEnrollment $order): View
    {
        $order->load(['course:id,title', 'student:firebase_uid,name']);

        return view('admin.order', compact('order'));
    }

    public function learners(Request $request): View|JsonResponse
    {
        $filters = $request->validate(['search' => ['nullable', 'string', 'max:128']]);
        $registered = DB::table('users')->where('role', 'student')
            ->select(['id', 'name', 'email', 'firebase_uid', 'created_at']);
        $fromOrders = DB::table('course_enrollments')
            ->selectRaw('NULL as id, MAX(student_name) as name, NULL as email, student_uid as firebase_uid, MIN(created_at) as created_at')
            ->whereNotExists(fn ($user) => $user->selectRaw('1')->from('users')
                ->whereColumn('users.firebase_uid', 'course_enrollments.student_uid'))
            ->groupBy('student_uid');
        $query = DB::query()->fromSub($registered->unionAll($fromOrders), 'learner_directory')
            ->latest('created_at')->orderBy('firebase_uid')->orderBy('id');
        if (! empty($filters['search'])) {
            $search = '%'.$filters['search'].'%';
            $query->where(fn ($match) => $match->whereLike('name', $search)
                ->orWhereLike('email', $search)
                ->orWhereLike('firebase_uid', $search));
        }
        $learners = $query->paginate(20)->withQueryString();
        if ($request->routeIs('mobile.*')) {
            return response()->json($learners);
        }

        return view('admin.learners', compact('learners'));
    }
}

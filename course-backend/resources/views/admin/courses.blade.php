@extends('admin.layout')
@php
    $myCourses = request()->routeIs('admin.teacher.courses');
    $isAdmin = session('admin_role') === 'super_admin';
@endphp
@section('title', $myCourses ? 'My Courses' : 'Courses')

@section('content')
    @if(!$isAdmin && !$myCourses)
        <div class="course-toolbar">
            <span>Signed in as an instructor</span>
            <a class="btn light" href="{{ route('admin.teacher.courses') }}">Open My Courses</a>
        </div>
    @endif

    <div class="course-toolbar">
        <a class="btn" href="#create-course">+ Create course</a>
        @if($isAdmin)
            <a href="#course-list">Jump to teacher assignment</a>
        @endif
    </div>

    <section id="course-list" class="course-list" aria-label="Course list">
        @forelse($courses as $course)
            @php($published = $course->status === 'published')
            <article class="card course-row" id="course-{{ $course->id }}">
                @if($course->thumbnail_url)
                    <img class="course-thumb" src="{{ $course->thumbnail_url }}" alt="" loading="lazy">
                @endif
                <div class="course-overview">
                    <h2>{{ $course->title }}</h2>
                    <p class="muted">{{ $course->category?->name ?? 'Uncategorized' }} · {{ $course->instructor }}</p>
                    <p>{{ $course->lessons_count }} lessons · {{ $course->enrollments_count }} students · ${{ number_format($course->price, 2) }}</p>
                </div>
                <div class="course-controls">
                    <div class="actions">
                        <span class="pill {{ $published ? 'published' : 'draft' }}">{{ $published ? 'Public' : 'Draft' }}</span>
                        <form method="POST" action="{{ route('admin.courses.status', $course) }}">
                            @csrf
                            @method('PATCH')
                            <input type="hidden" name="status" value="{{ $published ? 'draft' : 'published' }}">
                            <button class="btn {{ $published ? 'light' : '' }}">{{ $published ? 'Move to draft' : 'Publish' }}</button>
                        </form>
                        <a class="btn light" href="{{ route($myCourses ? 'admin.teacher.courses.lessons' : 'admin.courses.lessons', $course) }}">Manage lessons</a>
                    </div>
                    @if($isAdmin)
                        @php($assignedTeacher = $teachers->get($course->owner_id))
                        <form class="field teacher-assignment" method="POST" action="{{ route('admin.courses.teacher.update', $course) }}">
                            @csrf
                            @method('PATCH')
                            <label for="teacher-{{ $course->id }}">Teacher for chat</label>
                            <div class="actions">
                                <select id="teacher-{{ $course->id }}" name="owner_id">
                                    <option value="">No teacher assigned</option>
                                    @foreach($teachers as $teacher)
                                        <option value="{{ $teacher->id }}" @selected($course->owner_id == $teacher->id)>{{ $teacher->name }}</option>
                                    @endforeach
                                </select>
                                <button class="btn light">Save teacher</button>
                            </div>
                            @if($teachers->isEmpty())
                                <small><a href="{{ route('admin.teachers') }}">Create a teacher account</a></small>
                            @elseif($assignedTeacher && !$assignedTeacher->active)
                                <small>Teacher account disabled</small>
                            @elseif($assignedTeacher && !$assignedTeacher->firebase_uid)
                                <small><a href="{{ route('admin.teachers') }}">Link Firebase account</a></small>
                            @elseif($assignedTeacher)
                                <small>Firebase account linked</small>
                            @endif
                        </form>
                    @endif
                </div>
                <details class="course-editor" @if(old('course_form') === 'course-'.$course->id) open @endif>
                    <summary>Edit course</summary>
                    <form class="form-grid" method="POST" enctype="multipart/form-data" action="{{ route('admin.courses.update', $course) }}">
                        @csrf
                        @method('PUT')
                        @include('admin.course-fields', ['editingCourse' => $course, 'formId' => 'course-'.$course->id])
                        <div class="full"><button class="btn">Save course</button></div>
                    </form>
                </details>
                <form class="course-delete" method="POST" action="{{ route('admin.courses.destroy', $course) }}" onsubmit="return confirm('Delete this course?')">
                    @csrf
                    @method('DELETE')
                    <button class="btn danger">Delete</button>
                </form>
            </article>
        @empty
            <p class="card muted">No courses yet.</p>
        @endforelse
        {{ $courses->links() }}
    </section>

    <section class="card" id="create-course">
        <h2>Create course</h2>
        <form class="form-grid" method="POST" enctype="multipart/form-data" action="{{ route($myCourses ? 'admin.teacher.courses.store' : 'admin.courses.store') }}">
            @csrf
            @include('admin.course-fields', ['editingCourse' => null, 'formId' => 'create'])
            <label class="field">
                <span>First lesson video <small>(optional, up to 100 MB)</small></span>
                <input name="video_file" type="file" accept=".mp4,.webm,.mov,video/mp4,video/webm,video/quicktime">
            </label>
            <label class="field">
                <span>First lesson title</span>
                <input name="lesson_title" maxlength="180" value="{{ old('course_form') === 'create' ? old('lesson_title') : '' }}" placeholder="Introduction">
            </label>
            <div class="full"><button class="btn">Create course</button></div>
        </form>
    </section>
@endsection

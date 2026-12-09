@extends('admin.layout')
@section('title', 'Edit lesson')
@section('content')
@php($lessonsRoute = session('admin_role') === 'instructor' ? 'admin.teacher.courses.lessons' : 'admin.courses.lessons')
<div class="course-toolbar"><a class="btn light" href="{{ route($lessonsRoute, $course) }}">Back to lessons</a><span>{{ $course->title }}</span></div>
<div class="card">
    <form class="form-grid" method="POST" enctype="multipart/form-data" action="{{ route('admin.lessons.update', $lesson) }}">
        @csrf @method('PUT')
        <label class="field">Lesson title<input name="title" value="{{ old('title', $lesson->title) }}" maxlength="180" required></label>
        <label class="field">Duration<input name="duration" value="{{ old('duration', $lesson->duration) }}" maxlength="20" placeholder="12:30"></label>
        <label class="field full">Description<textarea name="description" rows="3" maxlength="2000">{{ old('description', $lesson->description) }}</textarea></label>
        <label class="field">Video URL<input name="video_url" inputmode="url" value="{{ old('video_url', $lesson->video_url) }}" maxlength="255"></label>
        <label class="field">Replace video<input name="video_file" type="file" accept=".mp4,.webm,.mov,video/mp4,video/webm,video/quicktime"></label>
        <label class="field">Thumbnail URL<input name="thumbnail_url" inputmode="url" value="{{ old('thumbnail_url', $lesson->thumbnail_url) }}" maxlength="255"></label>
        <label class="field">Replace thumbnail<input name="thumbnail_file" type="file" accept="image/*"></label>
        <input type="hidden" name="is_preview" value="0">
        <label class="field-checkbox"><input type="checkbox" name="is_preview" value="1" @checked(old('is_preview', $lesson->is_preview))> Free preview</label>
        <div class="full"><button class="btn">Save lesson</button></div>
    </form>
</div>
@endsection

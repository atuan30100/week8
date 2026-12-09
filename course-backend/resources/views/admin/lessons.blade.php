@extends('admin.layout')
@section('title','Lessons · '.$course->title)
@section('content')
<div class="course-toolbar">
    <a class="btn light" href="{{ route(session('admin_role') === 'instructor' ? 'admin.teacher.courses' : 'admin.courses') }}">Back to courses</a>
    <span class="pill {{ $course->status === 'published' ? 'published' : 'draft' }}">{{ $course->status === 'published' ? 'Public' : 'Draft' }}</span>
    <form method="POST" action="{{ route('admin.courses.status', $course) }}">
        @csrf
        @method('PATCH')
        <input type="hidden" name="status" value="{{ $course->status === 'published' ? 'draft' : 'published' }}">
        <button class="btn">{{ $course->status === 'published' ? 'Move to draft' : 'Publish' }}</button>
    </form>
</div>
<div class="card" style="margin-bottom:16px"><h3>Add lesson</h3><form class="form-grid" method="POST" enctype="multipart/form-data" action="{{ route('admin.lessons.store',$course) }}">@csrf
<div class="field"><label>Lesson title</label><input name="title" required></div><div class="field"><label>Duration</label><input name="duration" placeholder="12:30"></div>
<div class="field full"><label>Description</label><textarea name="description" rows="3"></textarea></div>
<div class="field"><label>Video URL</label><input name="video_url" type="url" placeholder="https://..."></div><div class="field"><label>Upload video (up to 100 MB)</label><input name="video_file" type="file" accept=".mp4,.webm,.mov,video/mp4,video/webm,video/quicktime"></div>
<div class="field"><label>Thumbnail URL</label><input name="thumbnail_url" type="url"></div><div class="field"><label>Upload thumbnail (up to 5 MB)</label><input name="thumbnail_file" type="file" accept="image/*"></div>
<div><label><input type="checkbox" name="is_preview" value="1"> Free preview</label></div><div><button class="btn">Add lesson</button></div></form></div>
<div class="card table-wrap">
    <div class="section-heading"><h2>Course lessons</h2></div>
    <table class="table">
        <thead><tr><th>#</th><th>Title</th><th>Duration</th><th>Preview</th><th>Actions</th></tr></thead>
        <tbody>
            @forelse($course->lessons as $lesson)
                <tr>
                    <td>{{ $lesson->position }}</td><td>{{ $lesson->title }}</td><td>{{ $lesson->duration ?: '—' }}</td><td>{{ $lesson->is_preview ? 'Yes' : 'No' }}</td>
                    <td><div class="actions">
                        <a class="btn light" href="{{ route('admin.lessons.edit', $lesson) }}">Edit lesson</a>
                        <form method="POST" action="{{ route('admin.lessons.destroy',$lesson) }}" onsubmit="return confirm('Delete this lesson?')">
                            @csrf @method('DELETE')<button class="btn danger">Delete</button>
                        </form>
                    </div></td>
                </tr>
            @empty
                <tr><td colspan="5">No lessons yet.</td></tr>
            @endforelse
        </tbody>
    </table>
</div>
@endsection

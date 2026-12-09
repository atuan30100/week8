@extends('admin.layout')
@section('title','My Courses')
@section('content')
<div class="card" style="margin-bottom:16px"><h3>Create course</h3><form class="form-grid" method="POST" enctype="multipart/form-data" action="{{ route('admin.teacher.courses.store') }}">@csrf
<div class="field"><label>Title</label><input name="title" required></div><div class="field"><label>Instructor</label><input name="instructor" value="{{ session('admin_name') }}" required></div>
<div class="field"><label>Category</label><select name="category_id"><option value="">Uncategorized</option>@foreach($categories as $category)<option value="{{ $category->id }}">{{ $category->name }}</option>@endforeach</select></div><div class="field"><label>Level</label><select name="level"><option>Beginner</option><option>Intermediate</option><option>Advanced</option></select></div>
<div class="field"><label>Price</label><input name="price" type="number" step="0.01" min="0" value="0" required></div><div class="field"><label>Status</label><select name="status"><option value="draft">Draft</option><option value="published">Published</option></select></div>
<div class="field full"><label>Description</label><textarea name="description" rows="3"></textarea></div><div class="field"><label>Thumbnail URL</label><input name="thumbnail_url" type="url"></div><div class="field"><label>Upload thumbnail</label><input name="thumbnail_file" type="file" accept="image/*"></div>
<div><button class="btn">Create course</button></div></form></div>
<div class="card table-wrap"><table class="table"><thead><tr><th>Course</th><th>Category</th><th>Price</th><th>Lessons</th><th>Students</th><th>Status</th><th>Action</th></tr></thead><tbody>@foreach($courses as $course)<tr><td><b>{{ $course->title }}</b></td><td>{{ $course->category?->name ?: '—' }}</td><td>${{ number_format($course->price,2) }}</td><td>{{ $course->lessons_count }}</td><td>{{ $course->enrollments_count }}</td><td><span class="pill">{{ $course->status }}</span></td><td><a class="btn light" href="{{ route('admin.teacher.courses.lessons',$course) }}">Lessons</a></td></tr>@endforeach</tbody></table>{{ $courses->links() }}</div>
@endsection

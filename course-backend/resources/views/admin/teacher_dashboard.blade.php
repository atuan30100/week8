@extends('admin.layout')
@section('title','Teacher Dashboard')
@section('content')
<div class="grid">
  <div class="card metric"><div class="value">{{ $stats['courses'] }}</div><div class="label">My courses</div></div>
  <div class="card metric"><div class="value">{{ $stats['students'] }}</div><div class="label">Students</div></div>
  <div class="card metric"><div class="value">${{ number_format($stats['revenue'],2) }}</div><div class="label">Revenue</div></div>
  <div class="card metric"><div class="value">{{ $stats['lessons'] }}</div><div class="label">Lessons</div></div>
</div>
<section class="card" style="margin-top:16px">
  <div class="section-heading">
    <h2>My courses</h2>
    <div class="actions">
      <a class="btn light" href="{{ route('admin.catalog') }}">Published catalog</a>
      <a class="btn" href="{{ route('admin.teacher.courses') }}">Manage courses</a>
    </div>
  </div>
  @if($courses->isEmpty())
    <p class="muted">No courses are assigned to this account yet.</p>
    <a class="btn light" href="{{ route('admin.teacher.courses') }}#create-course">Create course</a>
  @else
    <div class="table-wrap">
      <table class="table">
        <thead><tr><th>Course</th><th>Lessons</th><th>Students</th><th>Status</th><th>Action</th></tr></thead>
        <tbody>
          @foreach($courses->take(8) as $course)
            <tr>
              <td>{{ $course->title }}</td><td>{{ $course->lessons_count }}</td><td>{{ $course->enrollments_count }}</td>
              <td>{{ $course->status === 'published' ? 'Public' : 'Draft' }}</td>
              <td><a class="btn light" href="{{ route('admin.teacher.courses.lessons', $course) }}">Manage lessons</a></td>
            </tr>
          @endforeach
        </tbody>
      </table>
    </div>
  @endif
</section>
@endsection

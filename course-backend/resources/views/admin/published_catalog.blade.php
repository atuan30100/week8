@extends('admin.layout')
@section('title','Published catalog')
@section('content')
<div class="course-toolbar">
  <span>{{ $courses->total() }} published courses</span>
  <a class="btn light" href="{{ route(session('admin_role') === 'instructor' ? 'admin.teacher.courses' : 'admin.courses') }}">Manage courses</a>
</div>
<div class="course-list">
  @forelse($courses as $course)
    <article class="card course-row">
      @if($course->thumbnail_url)<img class="course-thumb" src="{{ $course->thumbnail_url }}" alt="" loading="lazy">@endif
      <div class="course-overview">
        <h2>{{ $course->title }}</h2>
        <p class="muted">{{ $course->category?->name ?? 'Uncategorized' }} · {{ $course->instructor }}</p>
        <p>{{ $course->lessons_count }} lessons · ${{ number_format($course->price, 2) }}</p>
      </div>
      <span class="pill published">Public</span>
    </article>
  @empty
    <p class="card muted">No published courses yet.</p>
  @endforelse
</div>
{{ $courses->links() }}
@endsection

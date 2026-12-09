@extends('admin.layout')
@section('title','Super Admin Dashboard')
@section('content')
<div class="grid">
  <div class="card metric"><div class="value">{{ $stats['courses'] }}</div><div class="label">Courses</div></div>
  <div class="card metric"><div class="value">{{ $stats['students'] }}</div><div class="label">Students</div></div>
  <div class="card metric"><div class="value">${{ number_format($stats['revenue'],2) }}</div><div class="label">Revenue</div></div>
  <div class="card metric"><div class="value">{{ $stats['lessons'] }}</div><div class="label">Lessons</div></div>
  <div class="card metric"><a href="{{ route('admin.users') }}"><div class="value">{{ $stats['users'] }}</div><div class="label">User accounts</div></a></div>
  <div class="card metric"><a href="{{ route('admin.orders') }}"><div class="value">{{ $stats['orders'] }}</div><div class="label">Orders</div></a></div>
</div>
<div class="dashboard-panels">
  <div class="card"><div class="section-heading"><h3>Recent courses</h3><a class="btn light" href="{{ route('admin.courses') }}">All courses</a></div><div class="table-wrap"><table class="table"><thead><tr><th>Course</th><th>Instructor</th><th>Lessons</th><th>Status</th></tr></thead><tbody>@foreach($courses->take(8) as $course)<tr><td><a href="{{ route('admin.courses.lessons', $course) }}">{{ $course->title }}</a></td><td>{{ $course->instructor }}</td><td>{{ $course->lessons_count }}</td><td><span class="pill">{{ $course->status === 'published' ? 'Public' : 'Draft' }}</span></td></tr>@endforeach</tbody></table></div></div>
  <div class="card"><div class="section-heading"><h3>Recent orders</h3><a class="btn light" href="{{ route('admin.orders') }}">All orders</a></div><div class="table-wrap"><table class="table"><thead><tr><th>Order</th><th>Course</th><th>Amount</th></tr></thead><tbody>@forelse($recentEnrollments as $item)<tr><td><a href="{{ route('admin.orders.show', $item) }}">#{{ $item->id }}</a></td><td>{{ $item->course?->title }}</td><td>${{ number_format($item->amount,2) }}</td></tr>@empty<tr><td colspan="3">No orders yet.</td></tr>@endforelse</tbody></table></div></div>
</div>
@endsection

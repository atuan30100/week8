@extends('admin.layout')
@section('title','Course orders')
@section('content')
<form class="card form-grid directory-filters" action="{{ route('admin.orders') }}">
  <label class="field">
    <span>Search</span>
    <input type="search" name="search" value="{{ request('search') }}" placeholder="Student or course" maxlength="128">
  </label>
  <label class="field">
    <span>Course</span>
    <select name="course_id"><option value="">All courses</option>
      @foreach($courses as $course)
        <option value="{{ $course->id }}" @selected(request('course_id') == $course->id)>{{ $course->title }}</option>
      @endforeach
    </select>
  </label>
  <label class="field">
    <span>Status</span>
    <select name="status"><option value="">All statuses</option>
      @foreach($statuses as $status)
        <option value="{{ $status }}" @selected(request('status') === $status)>{{ ucfirst($status) }}</option>
      @endforeach
    </select>
  </label>
  <div class="actions"><button class="btn">Filter</button><a class="btn light" href="{{ route('admin.orders') }}">Clear</a></div>
</form>
<div class="card table-wrap">
  <div class="section-heading"><h2>Orders</h2><span>{{ $orders->total() }} orders</span></div>
  <table class="table">
    <thead><tr><th>Order</th><th>Student</th><th>Course</th><th>Amount</th><th>Status</th><th>Date</th><th>Action</th></tr></thead>
    <tbody>
      @forelse($orders as $order)
        <tr>
          <td>#{{ $order->id }}</td><td>{{ $order->student_name ?: ($order->student?->name ?? $order->student_uid) }}</td><td>{{ $order->course?->title ?? '—' }}</td>
          <td>${{ number_format($order->amount, 2) }}</td><td><span class="pill">{{ ucfirst($order->status) }}</span></td>
          <td>{{ $order->created_at->format('Y-m-d') }}</td>
          <td><a class="btn light" href="{{ route('admin.orders.show', $order) }}">View order</a></td>
        </tr>
      @empty
        <tr><td colspan="7">No matching orders.</td></tr>
      @endforelse
    </tbody>
  </table>
  {{ $orders->links() }}
</div>
@endsection

@extends('admin.layout')
@section('title', 'Order #'.$order->id)
@section('content')
<div class="course-toolbar"><a class="btn light" href="{{ route('admin.orders') }}">Back to orders</a></div>
<section class="card">
  <dl class="record-details">
    <dt>Course</dt><dd>{{ $order->course?->title ?? '—' }}</dd>
    @if($order->student_name || $order->student)<dt>Student</dt><dd>{{ $order->student_name ?: $order->student?->name }}</dd>@endif
    <dt>Student UID</dt><dd>{{ $order->student_uid }}</dd>
    <dt>Amount</dt><dd>${{ number_format($order->amount, 2) }}</dd>
    <dt>Status</dt><dd><span class="pill">{{ ucfirst($order->status) }}</span></dd>
    <dt>Created</dt><dd>{{ $order->created_at->format('Y-m-d H:i') }}</dd>
  </dl>
</section>
@endsection

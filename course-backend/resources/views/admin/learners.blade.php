@extends('admin.layout')
@section('title','Users')
@section('content')
<div class="course-toolbar">
  <a class="btn" href="{{ route('admin.users') }}">Learners</a>
  <a class="btn light" href="{{ route('admin.teachers') }}">Teacher accounts</a>
</div>
<form class="card form-grid directory-filters" action="{{ route('admin.users') }}">
  <label class="field"><span>Find learner</span><input type="search" name="search" value="{{ request('search') }}" placeholder="Name, email or UID" maxlength="128"></label>
  <div class="actions"><button class="btn">Search</button><a class="btn light" href="{{ route('admin.users') }}">Clear</a></div>
</form>
<div class="card table-wrap">
  <div class="section-heading"><h2>Learners</h2><span>{{ $learners->total() }} learners</span></div>
  <table class="table">
    <thead><tr><th>Name</th><th>Email</th><th>Firebase account</th><th>Orders</th></tr></thead>
    <tbody>
      @forelse($learners as $learner)
        <tr>
          <td>{{ $learner->name ?: $learner->firebase_uid }}</td><td>{{ $learner->email ?: '—' }}</td>
          <td>{{ $learner->id === null ? 'From orders' : ($learner->firebase_uid ? 'Linked' : '—') }}</td>
          <td>@if($learner->firebase_uid)<a href="{{ route('admin.orders', ['search' => $learner->firebase_uid]) }}">View orders</a>@else — @endif</td>
        </tr>
      @empty
        <tr><td colspan="4">No matching learner accounts.</td></tr>
      @endforelse
    </tbody>
  </table>
  {{ $learners->links() }}
</div>
@endsection

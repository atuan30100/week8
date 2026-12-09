@extends('admin.layout')
@section('title','Teachers')
@section('content')
<div class="course-toolbar">
    <a class="btn light" href="{{ route('admin.users') }}">Learners</a>
    <a class="btn" href="{{ route('admin.teachers') }}">Teacher accounts</a>
</div>
<form class="card form-grid directory-filters" action="{{ route('admin.teachers') }}">
    <label class="field"><span>Find teacher</span><input type="search" name="search" value="{{ request('search') }}" placeholder="Name or email" maxlength="128"></label>
    <div class="actions"><button class="btn">Search</button><a class="btn light" href="{{ route('admin.teachers') }}">Clear</a></div>
</form>
<div class="card" style="margin-bottom:16px"><h3>Create teacher account</h3><form class="form-grid" method="POST" action="{{ route('admin.teachers.store') }}">@csrf
<div class="field"><label>Full name</label><input name="name" required></div><div class="field"><label>Email</label><input name="email" type="email" required></div>
<div class="field"><label>Password</label><input name="password" type="password" minlength="6" required></div><div><label><input type="checkbox" name="active" value="1" checked> Active account</label></div><div><button class="btn">Create teacher</button></div></form></div>
<div class="card table-wrap"><table class="table"><thead><tr><th>Teacher</th><th>Email</th><th>Status</th><th>Joined</th><th>Chat account</th><th>Action</th></tr></thead><tbody>@foreach($teachers as $teacher)<tr><td><b>{{ $teacher->name }}</b></td><td>{{ $teacher->email }}</td><td><span class="pill">{{ $teacher->active?'Active':'Disabled' }}</span></td><td>{{ $teacher->created_at->format('Y-m-d') }}</td><td>
@if(session('admin_role') === 'super_admin')
<form method="POST" action="{{ route('admin.teachers.chat.update', $teacher) }}">
    @csrf
    @method('PATCH')
    <div class="field">
        <label for="firebase-uid-{{ $teacher->id }}">Firebase Authentication UID</label>
        <input id="firebase-uid-{{ $teacher->id }}" name="firebase_uid" value="{{ $teacher->firebase_uid }}" maxlength="128">
    </div>
    <button class="btn light" type="submit">Save chat account</button>
</form>
@endif
</td><td>
    <details>
        <summary>Edit account</summary>
        <form class="field" method="POST" action="{{ route('admin.teachers.update', $teacher) }}">
            @csrf @method('PATCH')
            <label class="field">Name<input name="name" value="{{ $teacher->name }}" maxlength="120" required></label>
            <label class="field">Email<input type="email" name="email" value="{{ $teacher->email }}" required></label>
            <label class="field">New password (optional)<input type="password" name="password" minlength="6" autocomplete="new-password"></label>
            <label class="field">Account status<select name="active">
                <option value="1" @selected($teacher->active)>Active</option>
                <option value="0" @selected(!$teacher->active)>Disabled</option>
            </select></label>
            <button class="btn">Save account</button>
        </form>
    </details>
    <form method="POST" action="{{ route('admin.teachers.destroy',$teacher) }}" onsubmit="return confirm('Delete this teacher account?')">@csrf @method('DELETE')<button class="btn danger">Delete</button></form>
</td></tr>@endforeach</tbody></table>{{ $teachers->links() }}</div>
@endsection

@extends('admin.layout')
@section('title','Categories')
@section('content')
<div class="card" style="margin-bottom:16px"><form class="form-grid" method="POST" action="{{ route('admin.categories.store') }}">@csrf<div class="field"><label>Category name</label><input name="name" required></div><div class="field"><label>Icon name</label><input name="icon" placeholder="school, code, brush"></div><div><button class="btn">Create category</button></div></form></div>
<div class="card table-wrap"><table class="table"><thead><tr><th>Name</th><th>Slug</th><th>Courses</th></tr></thead><tbody>@foreach($categories as $category)<tr><td>{{ $category->name }}</td><td>{{ $category->slug }}</td><td>{{ $category->courses_count }}</td></tr>@endforeach</tbody></table>{{ $categories->links() }}</div>

@foreach($categories as $category)
<details class="card" style="margin-top:14px"><summary style="cursor:pointer;font-weight:800">Edit {{ $category->name }}</summary>
<form class="form-grid" style="margin-top:16px" method="POST" action="{{ route('admin.categories.update',$category) }}">@csrf @method('PUT')
<div class="field"><label>Category name</label><input name="name" value="{{ $category->name }}" required></div><div class="field"><label>Icon name</label><input name="icon" value="{{ $category->icon }}"></div>
<div><button class="btn">Save category</button></div></form>
<form style="margin-top:10px" method="POST" action="{{ route('admin.categories.destroy',$category) }}" onsubmit="return confirm('Delete this category?')">@csrf @method('DELETE')<button class="btn danger">Delete category</button></form></details>
@endforeach
@endsection

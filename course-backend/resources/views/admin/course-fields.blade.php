@php
    $value = fn ($field, $default = null) => old('course_form') === $formId
        ? old($field, $default)
        : ($editingCourse?->{$field} ?? $default);
@endphp
<input type="hidden" name="course_form" value="{{ $formId }}">
<label class="field">
    <span>Title</span>
    <input name="title" maxlength="180" value="{{ $value('title') }}" required>
</label>
<label class="field">
    <span>Instructor display name</span>
    <input name="instructor" maxlength="120" value="{{ $value('instructor', $isAdmin ? 'Learnify Team' : session('admin_name', 'Learnify Team')) }}" required>
</label>
@if($isAdmin && !$editingCourse)
    <label class="field">
        <span>Course teacher</span>
        <select name="owner_id">
            <option value="">No teacher assigned</option>
            @foreach($teachers as $teacher)
                <option value="{{ $teacher->id }}" @selected($value('owner_id') == $teacher->id)>{{ $teacher->name }}</option>
            @endforeach
        </select>
    </label>
@endif
<label class="field">
    <span>Category</span>
    <select name="category_id">
        <option value="">Uncategorized</option>
        @foreach($categories as $category)
            <option value="{{ $category->id }}" @selected($value('category_id') == $category->id)>{{ $category->name }}</option>
        @endforeach
    </select>
</label>
<label class="field">
    <span>Level</span>
    <select name="level">
        @foreach(array_unique(['Beginner', 'Intermediate', 'Advanced', $value('level', 'Beginner')]) as $level)
            <option @selected($value('level', 'Beginner') === $level)>{{ $level }}</option>
        @endforeach
    </select>
</label>
<label class="field">
    <span>Price</span>
    <input name="price" type="number" min="0" max="99999999.99" step="0.01" value="{{ $value('price', 0) }}" required>
</label>
<label class="field">
    <span>Status</span>
    <select name="status">
        <option value="draft" @selected($value('status', 'draft') === 'draft')>Draft</option>
        <option value="published" @selected($value('status') === 'published')>Public</option>
    </select>
</label>
<label class="field full">
    <span>Description</span>
    <textarea name="description" rows="4">{{ $value('description') }}</textarea>
</label>
<label class="field">
    <span>Thumbnail URL</span>
    <input name="thumbnail_url" inputmode="url" maxlength="255" value="{{ $value('thumbnail_url') }}" placeholder="https://…">
</label>
<label class="field">
    <span>Upload thumbnail <small>(up to 5 MB)</small></span>
    <input name="thumbnail_file" type="file" accept="image/*">
</label>
@if($isAdmin)
    <label class="field">
        <span>Rating</span>
        <input name="rating" type="number" min="0" max="5" step="0.01" value="{{ $value('rating', 0) }}">
    </label>
    <label class="field-checkbox">
        <input type="checkbox" name="recommended" value="1" @checked($value('recommended'))> Recommended
    </label>
@endif

<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Lesson extends Model
{
    protected $fillable = ['course_id', 'title', 'duration', 'thumbnail_url', 'description', 'video_url', 'video_path', 'is_preview', 'position'];

    protected function casts(): array
    {
        return ['is_preview' => 'boolean'];
    }

    public function course()
    {
        return $this->belongsTo(Course::class);
    }
}

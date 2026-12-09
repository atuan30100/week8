<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Lesson extends Model
{
    protected $fillable = ['course_id', 'title', 'video_url', 'thumbnail_url', 'description', 'duration_seconds', 'position', 'is_preview'];
    protected $casts = ['is_preview' => 'boolean'];
    public function course(): BelongsTo { return $this->belongsTo(Course::class); }
}

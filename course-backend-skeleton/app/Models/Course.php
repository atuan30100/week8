<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Course extends Model
{
    protected $fillable = ['instructor_id', 'title', 'category', 'description', 'image_url', 'price', 'level', 'published_at'];
    protected $casts = ['price' => 'decimal:2', 'published_at' => 'datetime'];
    public function instructor(): BelongsTo { return $this->belongsTo(User::class, 'instructor_id'); }
    public function lessons(): HasMany { return $this->hasMany(Lesson::class)->orderBy('position'); }
    public function students(): BelongsToMany { return $this->belongsToMany(User::class, 'enrollments')->withPivot(['progress', 'enrolled_at']); }
}

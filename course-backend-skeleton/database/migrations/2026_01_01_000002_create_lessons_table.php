<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void { Schema::create('lessons', function (Blueprint $table) { $table->id(); $table->foreignId('course_id')->constrained()->cascadeOnDelete(); $table->string('title'); $table->text('video_url')->nullable(); $table->unsignedInteger('duration_seconds')->default(0); $table->unsignedInteger('position'); $table->boolean('is_preview')->default(false); $table->timestamps(); }); }
    public function down(): void { Schema::dropIfExists('lessons'); }
};

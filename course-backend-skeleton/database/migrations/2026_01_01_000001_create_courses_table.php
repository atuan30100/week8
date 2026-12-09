<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void { Schema::create('courses', function (Blueprint $table) { $table->id(); $table->foreignId('instructor_id')->constrained('users')->cascadeOnDelete(); $table->string('title'); $table->string('category')->index(); $table->text('description'); $table->string('image_url')->nullable(); $table->decimal('price', 8, 2); $table->string('level')->default('Beginner'); $table->timestamp('published_at')->nullable()->index(); $table->timestamps(); }); }
    public function down(): void { Schema::dropIfExists('courses'); }
};

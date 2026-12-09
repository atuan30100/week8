<?php

namespace Database\Seeders;

use App\Models\Course;
use App\Models\User;
use Illuminate\Database\Seeder;

class CourseSeeder extends Seeder
{
    public function run(): void
    {
        $teacher = User::firstOrCreate(['email' => 'teacher@example.com'], ['name' => 'Sarah Johnson', 'password' => bcrypt('password'), 'role' => 'instructor']);
        foreach ([['Flutter & Dart: Build Real Apps', 'Development', 49.99], ['UI/UX Design Masterclass', 'Design', 39.99], ['Python for Data Science', 'Data Science', 59.00]] as [$title, $category, $price]) {
            Course::firstOrCreate(['title' => $title], ['instructor_id' => $teacher->id, 'category' => $category, 'description' => 'A practical, project-based course for building real skills.', 'price' => $price, 'level' => 'Beginner', 'published_at' => now()]);
        }
    }
}

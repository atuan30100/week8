<?php

namespace Tests\Feature;

use App\Models\Course;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class AdminCourseManagementTest extends TestCase
{
    use RefreshDatabase;

    public function test_an_instructor_can_create_a_draft_with_a_thumbnail_and_first_video_then_publish_it(): void
    {
        Storage::fake('public');
        $teacher = User::factory()->create(['role' => 'instructor', 'active' => true]);
        $this->withSession([
            'admin_authenticated' => true,
            'admin_role' => 'instructor',
            'admin_user_id' => $teacher->id,
        ]);

        $this->post(route('admin.teacher.courses.store'), $this->courseInput() + [
            'thumbnail_file' => UploadedFile::fake()->create('cover.png', 32, 'image/png'),
            'video_file' => UploadedFile::fake()->create('intro.mp4', 3072, 'video/mp4'),
            'lesson_title' => 'Welcome',
        ])->assertSessionHasNoErrors()->assertRedirect();

        $course = Course::sole();
        $lesson = $course->lessons()->sole();
        $this->assertEquals($teacher->id, $course->owner_id);
        $this->assertSame('Welcome', $lesson->title);
        $this->assertStringStartsWith('/storage/course-thumbnails/', $course->thumbnail_url);
        Storage::disk('public')->assertExists([
            substr($course->thumbnail_url, strlen('/storage/')),
            $lesson->video_path,
        ]);

        $this->get(route('admin.teacher.courses'))->assertOk()->assertSee('Publish');
        $this->getJson('/api/courses/'.$course->id)->assertNotFound();

        $statusRoute = route('admin.courses.status', $course);
        $this->patch($statusRoute, ['status' => 'published'])->assertSessionHasNoErrors()->assertRedirect();
        $thumbnail = route('catalog.thumbnail', [
            'directory' => 'course-thumbnails',
            'file' => basename($course->thumbnail_url),
        ]);
        $this->getJson('/api/courses')->assertOk()
            ->assertJsonPath('data.0.thumbnail_url', $thumbnail);
        $this->getJson('/api/courses/'.$course->id)->assertOk()
            ->assertJsonPath('course.thumbnail_url', $thumbnail)
            ->assertJsonPath('lessons.0.video_url', url($lesson->video_url));
        $this->get($thumbnail, ['Origin' => 'http://localhost:55984'])
            ->assertOk()->assertHeader('Access-Control-Allow-Origin', '*');

        $this->patch($statusRoute, ['status' => 'draft'])->assertSessionHasNoErrors()->assertRedirect();
        $this->getJson('/api/courses/'.$course->id)->assertNotFound();
        $this->assertSame($course->thumbnail_url, $course->fresh()->thumbnail_url);
    }

    public function test_relative_media_urls_survive_edits_and_the_admin_can_replace_a_course_thumbnail(): void
    {
        Storage::fake('public');
        $this->withSession(['admin_authenticated' => true, 'admin_role' => 'super_admin']);
        $this->post(route('admin.courses.store'), $this->courseInput() + [
            'thumbnail_file' => UploadedFile::fake()->create('cover.png', 32, 'image/png'),
            'video_file' => UploadedFile::fake()->create('intro.mp4', 32, 'video/mp4'),
        ])->assertSessionHasNoErrors()->assertRedirect();
        $course = Course::sole();
        $lesson = $course->lessons()->sole();

        $this->put(route('admin.courses.update', $course), $this->courseInput() + [
            'thumbnail_url' => $course->thumbnail_url,
            'thumbnail_file' => UploadedFile::fake()->create('new-cover.png', 32, 'image/png'),
        ])->assertSessionHasNoErrors()->assertRedirect();
        $this->assertNotSame($course->thumbnail_url, $course->fresh()->thumbnail_url);

        $this->put(route('admin.lessons.update', $lesson), [
            'title' => 'Renamed lesson',
            'video_url' => $lesson->video_url,
        ])->assertSessionHasNoErrors()->assertRedirect();
        $this->assertSame($lesson->video_url, $lesson->fresh()->video_url);
    }

    public function test_an_invalid_video_does_not_create_a_course_and_other_instructors_cannot_publish_it(): void
    {
        Storage::fake('public');
        $teacher = User::factory()->create(['role' => 'instructor', 'active' => true]);
        $other = User::factory()->create(['role' => 'instructor', 'active' => true]);
        $this->withSession([
            'admin_authenticated' => true,
            'admin_role' => 'instructor',
            'admin_user_id' => $teacher->id,
        ]);

        $this->post(route('admin.courses.store'), $this->courseInput() + [
            'video_file' => UploadedFile::fake()->create('not-video.txt', 4, 'text/plain'),
        ])->assertSessionHasErrors('video_file');
        $this->assertDatabaseCount('courses', 0);

        $course = Course::create($this->courseInput() + [
            'owner_id' => $other->id,
            'slug' => 'other-course',
        ]);
        $this->patch(route('admin.courses.status', $course), ['status' => 'published'])->assertForbidden();
        $this->assertSame('draft', $course->fresh()->status);
    }

    private function courseInput(): array
    {
        return [
            'title' => 'Getting started',
            'instructor' => 'Course teacher',
            'level' => 'Beginner',
            'price' => 0,
            'status' => 'draft',
        ];
    }
}

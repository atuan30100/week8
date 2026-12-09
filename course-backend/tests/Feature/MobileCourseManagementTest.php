<?php

namespace Tests\Feature;

use App\Models\Course;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class MobileCourseManagementTest extends TestCase
{
    use RefreshDatabase;

    public function test_verified_instructors_manage_their_own_courses_from_the_mobile_api(): void
    {
        Storage::fake('public');
        $teacher = User::factory()->create(['role' => 'instructor', 'active' => true]);
        $other = User::factory()->create(['role' => 'instructor', 'active' => true]);
        $otherCourse = Course::create([
            'owner_id' => $other->id, 'title' => 'Other course',
            'slug' => 'other-course', 'instructor' => $other->name,
        ]);
        $this->firebaseAccount($teacher->email);
        $headers = ['Accept' => 'application/json', 'Authorization' => 'Bearer test-firebase-token'];

        $details = [
            'title' => 'Mobile course', 'instructor' => $teacher->name,
            'status' => 'draft', 'level' => 'Beginner', 'price' => 0,
        ];
        $created = $this->post('/api/manage/courses', $details + [
            'thumbnail_file' => UploadedFile::fake()->create('cover.png', 32, 'image/png'),
            'video_file' => UploadedFile::fake()->create('intro.mp4', 3072, 'video/mp4'),
        ], $headers)->assertCreated();
        $id = $created->json('id');
        $this->assertDatabaseHas('courses', ['id' => $id, 'owner_id' => $teacher->id]);

        $this->getJson('/api/manage/courses', $headers)->assertOk()
            ->assertJsonPath('role', 'instructor')->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.id', $id);
        $lesson = $this->getJson("/api/manage/courses/{$id}/lessons", $headers)
            ->assertOk()->assertJsonCount(1, 'data')->json('data.0.id');
        $this->post("/api/manage/lessons/{$lesson}", [
            '_method' => 'PUT', 'title' => 'Updated lesson',
        ], $headers)->assertOk();
        $this->assertDatabaseHas('lessons', ['id' => $lesson, 'title' => 'Updated lesson']);

        $this->post("/api/manage/courses/{$id}", [
            ...$details, '_method' => 'PUT', 'title' => 'Edited on Android',
        ], $headers)->assertOk();
        $this->patchJson("/api/manage/courses/{$id}/status", ['status' => 'published'], $headers)
            ->assertOk()->assertJsonPath('status', 'published');
        $this->getJson("/api/courses/{$id}")->assertOk()
            ->assertJsonPath('course.title', 'Edited on Android');

        $this->patchJson("/api/manage/courses/{$otherCourse->id}/status", ['status' => 'published'], $headers)
            ->assertForbidden();
        $this->getJson("/api/manage/courses/{$otherCourse->id}/lessons", $headers)->assertForbidden();
    }

    public function test_mobile_access_uses_the_verified_identity_and_the_explicit_admin_email(): void
    {
        config(['services.firebase.admin_email' => 'admin@example.com']);
        $this->getJson('/api/manage/courses')->assertUnauthorized();

        $headers = ['Authorization' => 'Bearer test-firebase-token'];
        Http::fake(['https://identitytoolkit.googleapis.com/*' => Http::sequence()
            ->push(['users' => [['localId' => 'mobile-test-uid', 'email' => 'admin@example.com', 'emailVerified' => false]]])
            ->push(['users' => [['localId' => 'mobile-test-uid', 'email' => 'student@example.com', 'emailVerified' => true]]])
            ->push(['users' => [['localId' => 'mobile-test-uid', 'email' => 'admin@example.com', 'emailVerified' => true]]])]);
        $this->getJson('/api/manage/courses', $headers)->assertForbidden();
        $this->getJson('/api/manage/courses', $headers)->assertForbidden();
        $this->getJson('/api/manage/courses', $headers)->assertOk()->assertJsonPath('role', 'super_admin');
    }

    private function firebaseAccount(string $email): void
    {
        Http::fake(['https://identitytoolkit.googleapis.com/*' => Http::response(['users' => [[
            'localId' => 'mobile-test-uid', 'email' => $email, 'emailVerified' => true,
        ]]])]);
    }
}

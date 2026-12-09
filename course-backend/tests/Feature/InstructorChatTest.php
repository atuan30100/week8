<?php

namespace Tests\Feature;

use App\Models\Course;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class InstructorChatTest extends TestCase
{
    use RefreshDatabase;

    public function test_the_catalog_exposes_only_the_linked_active_instructor_chat_uid(): void
    {
        $teacher = User::factory()->create(['role' => 'instructor', 'active' => true]);
        $course = Course::create([
            'title' => 'Flutter basics',
            'slug' => 'flutter-basics',
            'instructor' => 'Course teacher',
            'status' => 'published',
        ]);

        $this->getJson('/api/courses')->assertOk()->assertJsonPath('data.0.instructor_chat_uid', null);

        $this->withSession(['admin_authenticated' => true, 'admin_role' => 'super_admin']);
        $this->get(route('admin.courses'))->assertOk()
            ->assertSee('Jump to teacher assignment')
            ->assertSee('Teacher for chat');
        $this->patch(route('admin.courses.teacher.update', $course), ['owner_id' => $teacher->id])
            ->assertRedirect()
            ->assertSessionHasNoErrors();
        $this->assertEquals($teacher->id, $course->fresh()->owner_id);
        $this->get(route('admin.courses'))->assertOk()->assertSee('Link Firebase account');

        $this->patch(route('admin.teachers.chat.update', $teacher), ['firebase_uid' => 'teacher-firebase-uid'])
            ->assertRedirect()
            ->assertSessionHasNoErrors();
        $this->get(route('admin.courses'))->assertOk()->assertSee('Firebase account linked');

        $this->getJson('/api/courses')->assertOk()
            ->assertJsonPath('data.0.instructor_chat_uid', 'teacher-firebase-uid')
            ->assertJsonMissingPath('data.0.owner');
        $this->getJson('/api/courses/'.$course->id)->assertOk()
            ->assertJsonPath('course.instructor_chat_uid', 'teacher-firebase-uid')
            ->assertJsonMissingPath('course.owner');

        $teacher->update(['active' => false]);
        $this->getJson('/api/courses/'.$course->id)->assertOk()
            ->assertJsonPath('course.instructor_chat_uid', null);

        $this->patch(route('admin.courses.teacher.update', $course), ['owner_id' => ''])
            ->assertRedirect()
            ->assertSessionHasNoErrors();
        $this->assertNull($course->fresh()->owner_id);
    }

    public function test_an_instructor_cannot_change_a_chat_account_link(): void
    {
        $teacher = User::factory()->create(['role' => 'instructor']);

        $this->withSession(['admin_authenticated' => true, 'admin_role' => 'instructor', 'admin_user_id' => $teacher->id]);
        $this->get(route('admin.courses'))->assertOk()
            ->assertSee('Signed in as an instructor')
            ->assertSee('Open My Courses')
            ->assertDontSee('Teacher for chat');

        $this->patch(route('admin.teachers.chat.update', $teacher), ['firebase_uid' => 'other-firebase-uid'])
            ->assertForbidden();

        $this->assertNull($teacher->fresh()->firebase_uid);
    }

    public function test_instructor_creation_routes_use_the_signed_in_teacher_for_chat(): void
    {
        $teacher = User::factory()->create(['role' => 'instructor', 'firebase_uid' => null]);
        $otherTeacher = User::factory()->create(['role' => 'instructor']);
        $this->withSession(['admin_authenticated' => true, 'admin_role' => 'instructor', 'admin_user_id' => $teacher->id]);

        foreach (['admin.courses.store', 'admin.teacher.courses.store'] as $route) {
            $this->post(route($route), [
                'title' => $route,
                'instructor' => 'Display name',
                'owner_id' => $otherTeacher->id,
                'status' => 'published',
                'price' => 10,
                'level' => 'Beginner',
            ])->assertRedirect()->assertSessionHasNoErrors();

            $this->assertDatabaseHas('courses', ['title' => $route, 'owner_id' => $teacher->id]);
        }

        Http::fake(['https://identitytoolkit.googleapis.com/*' => Http::response(['users' => [[
            'localId' => 'creator-firebase-uid', 'email' => $teacher->email, 'emailVerified' => true,
        ]]])]);

        $this->postJson('/api/instructors/chat-account', [], ['Authorization' => 'Bearer firebase-id-token'])
            ->assertOk()->assertJsonPath('linked', true);
        $this->getJson('/api/courses')->assertOk()
            ->assertJsonPath('data.0.instructor_chat_uid', 'creator-firebase-uid')
            ->assertJsonPath('data.1.instructor_chat_uid', 'creator-firebase-uid');
    }

    public function test_automatic_linking_requires_verified_email_and_keeps_prior_links(): void
    {
        $teacher = User::factory()->create(['role' => 'instructor']);
        $headers = ['Authorization' => 'Bearer firebase-id-token'];
        Http::fake(['https://identitytoolkit.googleapis.com/*' => Http::sequence()
            ->push(['users' => [['localId' => 'other-uid', 'email' => $teacher->email, 'emailVerified' => false]]])
            ->push(['users' => [['localId' => 'other-uid', 'email' => $teacher->email, 'emailVerified' => true]]])]);

        $this->postJson('/api/instructors/chat-account', [], $headers)
            ->assertOk()->assertJsonPath('linked', false);
        $this->assertNull($teacher->fresh()->firebase_uid);

        $teacher->forceFill(['firebase_uid' => 'original-uid'])->save();
        $this->postJson('/api/instructors/chat-account', [], $headers)
            ->assertOk()->assertJsonPath('linked', false);
        $this->assertEquals('original-uid', $teacher->fresh()->firebase_uid);
    }
}

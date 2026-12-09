<?php

namespace Tests\Feature;

use App\Models\Course;
use App\Models\CourseEnrollment;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class AdminOperationsTest extends TestCase
{
    use RefreshDatabase;

    public function test_teachers_see_the_public_catalog_but_can_only_edit_their_own_lessons(): void
    {
        $teacher = User::factory()->create(['role' => 'instructor']);
        $own = $this->course('Owned course', 'published', $teacher->id);
        $other = $this->course('Unassigned course', 'published');
        $this->course('Hidden draft', 'draft');
        $lesson = $own->lessons()->create(['title' => 'Editable lesson']);
        $foreignLesson = $other->lessons()->create(['title' => 'Other lesson']);
        $this->withSession([
            'admin_authenticated' => true,
            'admin_role' => 'instructor',
            'admin_user_id' => $teacher->id,
        ]);

        $this->get(route('admin.teacher.dashboard'))->assertOk()
            ->assertSee('Owned course')->assertDontSee('Unassigned course');
        $this->get(route('admin.catalog'))->assertOk()
            ->assertSee('Unassigned course')->assertDontSee('Hidden draft');
        $this->get(route('admin.teacher.courses.lessons', $own))->assertOk()
            ->assertSee('Edit lesson');
        $this->get(route('admin.lessons.edit', $lesson))->assertOk()
            ->assertSee('Editable lesson');
        $this->put(route('admin.lessons.update', $lesson), [
            'title' => 'Updated lesson',
            'video_url' => 'https://youtu.be/4jGTmR3J7Qs',
            'is_preview' => '1',
        ])->assertSessionHasNoErrors()->assertRedirect();
        $this->assertDatabaseHas('lessons', ['id' => $lesson->id, 'title' => 'Updated lesson']);
        $this->get(route('admin.lessons.edit', $foreignLesson))->assertForbidden();
        $this->get(route('admin.orders'))->assertForbidden();
        $this->get(route('admin.users'))->assertForbidden();
        $this->get(route('admin.teachers'))->assertForbidden();
    }

    public function test_super_admin_can_view_all_courses_filter_orders_and_update_a_teacher(): void
    {
        $teacher = User::factory()->create(['role' => 'instructor']);
        $first = $this->course('Purchased course', 'published', $teacher->id);
        $second = $this->course('Unassigned draft', 'draft');
        $order = CourseEnrollment::create([
            'course_id' => $first->id, 'student_uid' => 'legacy-learner',
            'student_name' => 'First buyer', 'amount' => 12.50, 'status' => 'paid',
        ]);
        CourseEnrollment::create([
            'course_id' => $second->id, 'student_uid' => 'other-learner',
            'student_name' => 'Other buyer', 'amount' => 5, 'status' => 'paid',
        ]);
        $this->withSession(['admin_authenticated' => true, 'admin_role' => 'super_admin']);

        $this->get(route('admin.courses'))->assertOk()->assertSee('Unassigned draft');
        $this->get(route('admin.orders', ['course_id' => $first->id]))->assertOk()
            ->assertSee('First buyer')->assertDontSee('Other buyer');
        $this->get(route('admin.orders.show', $order))->assertOk()->assertSee('12.50');
        $this->get(route('admin.users'))->assertOk()->assertSee('First buyer');
        $password = $teacher->password;
        $this->patch(route('admin.teachers.update', $teacher), [
            'name' => 'Updated teacher', 'email' => $teacher->email, 'active' => '0',
        ])->assertSessionHasNoErrors()->assertRedirect();
        $this->assertFalse($teacher->fresh()->active);
        $this->assertSame($password, $teacher->fresh()->password);
    }

    public function test_verified_app_sign_in_records_a_learner_for_the_super_admin_directory(): void
    {
        Http::fake(['https://identitytoolkit.googleapis.com/*' => Http::response(['users' => [[
            'localId' => 'signed-in-learner', 'email' => 'learner@example.com',
            'displayName' => 'App learner', 'emailVerified' => true,
        ]]])]);
        $this->postJson('/api/instructors/chat-account', [], ['Authorization' => 'Bearer test-token'])
            ->assertOk()->assertJsonPath('linked', false);
        $this->assertDatabaseHas('users', [
            'firebase_uid' => 'signed-in-learner', 'email' => 'learner@example.com', 'role' => 'student',
        ]);
        $this->withSession(['admin_authenticated' => true, 'admin_role' => 'super_admin'])
            ->get(route('admin.users'))->assertOk()->assertSee('App learner');
    }

    private function course(string $title, string $status, ?int $owner = null): Course
    {
        return Course::create([
            'title' => $title, 'slug' => str($title)->slug()->toString(),
            'instructor' => 'Teacher', 'status' => $status, 'owner_id' => $owner,
        ]);
    }
}

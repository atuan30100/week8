<?php

use App\Http\Controllers\AdminController;
use App\Http\Controllers\AdminOperationsController;
use App\Http\Middleware\SuperAdminOnly;
use Illuminate\Support\Facades\Route;

Route::redirect('/', '/admin/login');

Route::prefix('admin')->name('admin.')->group(function () {
    Route::get('/login', [AdminController::class, 'loginForm'])->name('login');
    Route::post('/login', [AdminController::class, 'login'])->name('login.submit');

    Route::middleware(['admin.auth'])->group(function () {
        Route::get('/dashboard', [AdminController::class, 'dashboard'])->name('dashboard');
        Route::post('/logout', [AdminController::class, 'logout'])->name('logout');

        Route::get('/courses', [AdminController::class, 'courses'])->name('courses');
        Route::get('/catalog', [AdminController::class, 'publishedCatalog'])->name('catalog');
        Route::post('/courses', [AdminController::class, 'storeCourse'])->name('courses.store');
        Route::put('/courses/{course}', [AdminController::class, 'updateCourse'])->name('courses.update');
        Route::patch('/courses/{course}/status', [AdminController::class, 'updateCourseStatus'])->name('courses.status');
        Route::patch('/courses/{course}/teacher', [AdminController::class, 'updateCourseTeacher'])->name('courses.teacher.update');
        Route::delete('/courses/{course}', [AdminController::class, 'destroyCourse'])->name('courses.destroy');

        Route::get('/courses/{course}/lessons', [AdminController::class, 'lessons'])->name('courses.lessons');
        Route::post('/courses/{course}/lessons', [AdminController::class, 'storeLesson'])->name('lessons.store');
        Route::delete('/lessons/{lesson}', [AdminController::class, 'destroyLesson'])->name('lessons.destroy');
        Route::put('/lessons/{lesson}', [AdminController::class, 'updateLesson'])->name('lessons.update');
        Route::get('/lessons/{lesson}/edit', [AdminController::class, 'editLesson'])->name('lessons.edit');

        Route::middleware(SuperAdminOnly::class)->group(function () {
            Route::get('/categories', [AdminController::class, 'categories'])->name('categories');
            Route::post('/categories', [AdminController::class, 'storeCategory'])->name('categories.store');
            Route::put('/categories/{category}', [AdminController::class, 'updateCategory'])->name('categories.update');
            Route::delete('/categories/{category}', [AdminController::class, 'destroyCategory'])->name('categories.destroy');

            Route::get('/orders', [AdminOperationsController::class, 'orders'])->name('orders');
            Route::get('/orders/{order}', [AdminOperationsController::class, 'order'])->name('orders.show');
            Route::redirect('/enrollments', '/admin/orders')->name('enrollments');
            Route::get('/users', [AdminOperationsController::class, 'learners'])->name('users');
            Route::get('/teachers', [AdminController::class, 'teachers'])->name('teachers');
            Route::post('/teachers', [AdminController::class, 'storeTeacher'])->name('teachers.store');
            Route::patch('/teachers/{teacher}', [AdminController::class, 'updateTeacher'])->name('teachers.update');
            Route::patch('/teachers/{teacher}/chat', [AdminController::class, 'updateTeacherChat'])->name('teachers.chat.update');
            Route::delete('/teachers/{teacher}', [AdminController::class, 'destroyTeacher'])->name('teachers.destroy');
        });

        Route::prefix('teacher')->name('teacher.')->group(function () {
            Route::get('/dashboard', [AdminController::class, 'teacherDashboard'])->name('dashboard');
            Route::get('/courses', [AdminController::class, 'teacherCourses'])->name('courses');
            Route::post('/courses', [AdminController::class, 'storeTeacherCourse'])->name('courses.store');
            Route::get('/courses/{course}/lessons', [AdminController::class, 'lessons'])->name('courses.lessons');
            Route::post('/courses/{course}/lessons', [AdminController::class, 'storeLesson'])->name('lessons.store');
            Route::put('/lessons/{lesson}', [AdminController::class, 'updateLesson'])->name('lessons.update');
            Route::delete('/lessons/{lesson}', [AdminController::class, 'destroyLesson'])->name('lessons.destroy');
        });

        Route::get('/auth/google', [AdminController::class, 'redirectToGoogle'])->name('google.redirect');
        Route::get('/auth/google/callback', [AdminController::class, 'handleGoogleCallback'])->name('google.callback');
    });
});

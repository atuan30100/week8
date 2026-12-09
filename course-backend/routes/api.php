<?php

use App\Http\Controllers\AdminController;
use App\Http\Controllers\AdminOperationsController;
use App\Http\Controllers\CatalogController;
use App\Http\Controllers\InstructorChatAccountController;
use App\Http\Controllers\StripePaymentController;
use App\Http\Middleware\MobileCourseManager;
use App\Http\Middleware\SuperAdminOnly;
use Illuminate\Support\Facades\Route;

Route::get('/categories', [CatalogController::class, 'categories']);
Route::get('/courses', [CatalogController::class, 'index']);
Route::get('/courses/{course}', [CatalogController::class, 'show']);
Route::get('/thumbnails/{directory}/{file}', [CatalogController::class, 'thumbnail'])
    ->where(['directory' => CatalogController::THUMBNAIL_DIRECTORIES, 'file' => CatalogController::THUMBNAIL_FILENAME])
    ->name('catalog.thumbnail');
Route::post('/instructors/chat-account', InstructorChatAccountController::class)->middleware('throttle:30,1');
Route::post('/payments/checkout', [StripePaymentController::class, 'checkout']);
Route::post('/payments/verify', [StripePaymentController::class, 'verify']);

Route::prefix('manage')->name('mobile.')->middleware(['throttle:60,1', MobileCourseManager::class])
    ->group(function () {
        Route::get('/courses', [AdminController::class, 'courses'])->name('courses.index');
        Route::get('/catalog', [AdminController::class, 'publishedCatalog'])->name('catalog.index');
        Route::post('/courses', [AdminController::class, 'storeCourse'])->name('courses.store');
        Route::put('/courses/{course}', [AdminController::class, 'updateCourse'])->name('courses.update');
        Route::patch('/courses/{course}/status', [AdminController::class, 'updateCourseStatus'])->name('courses.status');
        Route::get('/courses/{course}/lessons', [AdminController::class, 'lessons'])->name('lessons.index');
        Route::post('/courses/{course}/lessons', [AdminController::class, 'storeLesson'])->name('lessons.store');
        Route::put('/lessons/{lesson}', [AdminController::class, 'updateLesson'])->name('lessons.update');
        Route::middleware(SuperAdminOnly::class)->group(function () {
            Route::get('/orders', [AdminOperationsController::class, 'orders'])->name('orders.index');
            Route::get('/users', [AdminOperationsController::class, 'learners'])->name('users.index');
            Route::get('/teachers', [AdminController::class, 'teachers'])->name('teachers.index');
            Route::post('/teachers', [AdminController::class, 'storeTeacher'])->name('teachers.store');
            Route::patch('/teachers/{teacher}', [AdminController::class, 'updateTeacher'])->name('teachers.update');
        });
    });

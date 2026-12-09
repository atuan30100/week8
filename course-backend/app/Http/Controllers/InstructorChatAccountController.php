<?php

namespace App\Http\Controllers;

use App\Models\User;
use App\Services\FirebaseAccountLookup;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

class InstructorChatAccountController extends Controller
{
    public function __invoke(Request $request, FirebaseAccountLookup $firebase): JsonResponse
    {
        $account = $firebase->verifiedAccount($request->bearerToken());
        if ($account === null) {
            return response()->json(['linked' => false]);
        }

        $teachers = User::where('role', 'instructor')->where('active', true)
            ->whereRaw('LOWER(email) = ?', [$account['email']])->limit(2)->get();
        if ($teachers->count() !== 1) {
            if ($teachers->isEmpty()) {
                $this->recordLearner($account);
            }

            return response()->json(['linked' => false]);
        }

        $teacher = $teachers->first();
        try {
            User::whereKey($teacher->id)->whereNull('firebase_uid')->update(['firebase_uid' => $account['uid']]);
        } catch (UniqueConstraintViolationException) {
            return response()->json(['linked' => false]);
        }

        return response()->json(['linked' => $teacher->fresh()?->firebase_uid === $account['uid']]);
    }

    /** @param array{uid: string, email: string, name: ?string} $account */
    private function recordLearner(array $account): void
    {
        if ($account['email'] === strtolower(trim((string) config('services.firebase.admin_email')))
            || User::where('firebase_uid', $account['uid'])->exists()) {
            return;
        }
        $user = User::whereRaw('LOWER(email) = ?', [$account['email']])->first();
        try {
            if ($user === null) {
                $name = trim($account['name'] ?? '');
                User::forceCreate([
                    'name' => Str::substr($name === '' ? Str::before($account['email'], '@') : $name, 0, 120),
                    'email' => $account['email'],
                    'firebase_uid' => $account['uid'],
                    'password' => Str::random(64),
                    'role' => 'student',
                ]);
            } elseif ($user->role === 'student') {
                User::whereKey($user->id)->whereNull('firebase_uid')->update(['firebase_uid' => $account['uid']]);
            }
        } catch (UniqueConstraintViolationException) {
            // The profile may have been linked by another sign-in request.
        }
    }
}

<?php

namespace App\Http\Middleware;

use App\Models\User;
use App\Services\FirebaseAccountLookup;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class MobileCourseManager
{
    public function __construct(private FirebaseAccountLookup $firebase) {}

    /**
     * Handle an incoming request.
     *
     * @param  Closure(Request): (Response)  $next
     */
    public function handle(Request $request, Closure $next): Response
    {
        $account = $this->firebase->verifiedAccount($request->bearerToken());
        abort_if($account === null, 403, 'Verify your email before managing courses.');

        $adminEmail = strtolower(trim((string) config('services.firebase.admin_email')));
        if ($adminEmail !== '' && $account['email'] === $adminEmail) {
            $request->attributes->set('course_manager_role', 'super_admin');
        } else {
            $teachers = User::where('role', 'instructor')->where('active', true)
                ->whereRaw('LOWER(email) = ?', [$account['email']])->limit(2)->get();
            $teacher = $teachers->first();
            abort_unless($teachers->count() === 1
                && ($teacher->firebase_uid === null || $teacher->firebase_uid === $account['uid']),
                403, 'This account does not have course management access.');
            $request->attributes->set('course_manager_role', 'instructor');
            $request->attributes->set('course_manager_user_id', $teacher->id);
        }

        return $next($request);
    }
}

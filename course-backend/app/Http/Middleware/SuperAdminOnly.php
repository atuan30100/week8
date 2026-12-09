<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class SuperAdminOnly
{
    /**
     * Handle an incoming request.
     *
     * @param  Closure(Request): (Response)  $next
     */
    public function handle(Request $request, Closure $next): Response
    {
        $role = $request->attributes->get('course_manager_role')
            ?? ($request->hasSession() ? $request->session()->get('admin_role') : null);
        abort_unless($role === 'super_admin', 403);

        return $next($request);
    }
}

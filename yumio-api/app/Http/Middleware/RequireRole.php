<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;

class RequireRole
{
    public function handle(Request $request, Closure $next, string ...$roles)
    {
        abort_unless(in_array($request->attributes->get('user')->role, $roles, true), 403, 'Your account cannot do this.');

        return $next($request);
    }
}

<?php

namespace App\Http\Middleware;

use Closure;
use Firebase\JWT\JWT;
use Firebase\JWT\Key;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Throwable;

class Authenticate
{
    public function handle(Request $request, Closure $next)
    {
        try {
            $claims = JWT::decode((string) $request->bearerToken(), new Key(config('yumio.jwt_secret'), 'HS256'));
        } catch (Throwable) {
            return response()->json(['message' => 'Please sign in.'], 401);
        }
        // Read on every request, so a deactivated account or a changed role applies at once.
        $user = DB::selectOne(
            'SELECT user_id, full_name, email, phone, role, store_id FROM users WHERE user_id = ? AND is_active',
            [$claims->sub]
        );
        if (! $user) {
            return response()->json(['message' => 'This account is not active.'], 401);
        }
        $request->attributes->set('user', $user);
        DB::statement('SET @app_user_id = ?', [$user->user_id]); // actor for audit_log triggers

        return $next($request);
    }
}

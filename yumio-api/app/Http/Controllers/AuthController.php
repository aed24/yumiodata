<?php

namespace App\Http\Controllers;

use Firebase\JWT\JWT;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;

class AuthController extends Controller
{
    public function register(Request $request)
    {
        $data = $request->validate([
            'full_name' => 'required|string|max:100',
            'email' => 'required|email|max:150',
            'phone' => ['required', 'regex:/^\+?[0-9]{10,15}$/'],
            'password' => 'required|string|min:8|max:72',
            'role' => 'in:CUSTOMER,CREATOR', // staff and admins are created in the admin panel
        ]);
        DB::insert(
            'INSERT INTO users (full_name, email, phone, password_hash, role) VALUES (?,?,?,?,?)',
            [$data['full_name'], $data['email'], $data['phone'], Hash::make($data['password']), $data['role'] ?? 'CUSTOMER']
        );

        return response()->json($this->session((int) DB::getPdo()->lastInsertId()), 201);
    }

    public function login(Request $request)
    {
        $data = $request->validate(['email' => 'required|string', 'password' => 'required|string']);
        $user = DB::selectOne('SELECT user_id, password_hash FROM users WHERE email = ? AND is_active', [$data['email']]);
        if (! $user || ! password_verify($data['password'], $user->password_hash)) {
            return response()->json(['message' => 'Email or password is incorrect.'], 401);
        }

        return $this->session($user->user_id);
    }

    public function me()
    {
        return response()->json($this->user());
    }

    /** KVKK erasure request: anonymizes the account. */
    public function destroy()
    {
        DB::statement('CALL sp_anonymize_user(?)', [$this->user()->user_id]);

        return response()->noContent();
    }

    private function session(int $userId): array
    {
        $token = JWT::encode(
            ['sub' => $userId, 'iat' => time(), 'exp' => time() + config('yumio.jwt_days') * 86400],
            config('yumio.jwt_secret'), 'HS256'
        );

        return ['token' => $token, 'user' => DB::selectOne(
            'SELECT user_id, full_name, email, phone, role, store_id FROM users WHERE user_id = ?', [$userId])];
    }
}

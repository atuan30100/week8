<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;

class AuthController extends Controller
{
    public function register(Request $request)
    {
        $data = $request->validate(['name' => 'required|string|max:120', 'email' => 'required|email|unique:users', 'password' => 'required|string|min:8']);
        $user = User::create([...$data, 'password' => Hash::make($data['password']), 'role' => 'student']);
        return response()->json(['user' => $user, 'token' => $user->createToken('course-app')->plainTextToken], 201);
    }

    public function login(Request $request)
    {
        $data = $request->validate(['email' => 'required|email', 'password' => 'required|string']);
        $user = User::where('email', $data['email'])->first();
        if (!$user || !Hash::check($data['password'], $user->password)) return response()->json(['message' => 'Invalid credentials'], 422);
        return response()->json(['user' => $user, 'token' => $user->createToken('course-app')->plainTextToken]);
    }

    public function me(Request $request) { return response()->json($request->user()); }
    public function logout(Request $request) { $request->user()->currentAccessToken()->delete(); return response()->json(['message' => 'Signed out']); }
}

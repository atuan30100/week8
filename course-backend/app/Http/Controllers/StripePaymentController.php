<?php

namespace App\Http\Controllers;

use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Http;

class StripePaymentController extends Controller
{
    private function stripeSecret(): string
    {
        return (string) config('services.stripe.secret');
    }

    public function checkout(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'amount' => ['required', 'integer', 'min:50'],
            'title' => ['required', 'string', 'max:255'],
            'type' => ['required', 'in:course,shop'],
            'course_id' => ['nullable', 'string', 'max:255'],
            'user_uid' => ['required', 'string', 'max:128'],
            'success_url' => ['required', 'string', 'regex:/^https?:\/\//'],
            'cancel_url' => ['required', 'string', 'regex:/^https?:\/\//'],
        ]);

        $secret = $this->stripeSecret();
        if ($secret === '') {
            return response()->json([
                'message' => 'Stripe secret key is not configured on the Laravel backend.',
            ], 503);
        }

        $response = Http::withToken($secret)
            ->withOptions(['verify' => app()->environment('production')])
            ->asForm()
            ->acceptJson()
            ->post('https://api.stripe.com/v1/checkout/sessions', [
                'mode' => 'payment',
                'success_url' => $validated['success_url'],
                'cancel_url' => $validated['cancel_url'],
                'line_items[0][quantity]' => 1,
                'line_items[0][price_data][currency]' => 'usd',
                'line_items[0][price_data][unit_amount]' => $validated['amount'],
                'line_items[0][price_data][product_data][name]' => $validated['title'],
                'metadata[user_uid]' => $validated['user_uid'],
                'metadata[type]' => $validated['type'],
                'metadata[course_id]' => $validated['course_id'] ?? '',
            ]);

        if (! $response->successful()) {
            return response()->json([
                'message' => 'Stripe could not create the checkout session.',
                'error' => $response->json('error.message'),
            ], 502);
        }

        return response()->json([
            'checkout_url' => $response->json('url'),
            'session_id' => $response->json('id'),
        ]);
    }

    public function verify(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'session_id' => ['required', 'string', 'starts_with:cs_'],
            'user_uid' => ['required', 'string', 'max:128'],
        ]);

        $secret = $this->stripeSecret();
        if ($secret === '') {
            return response()->json(['message' => 'Stripe is not configured.'], 503);
        }

        $response = Http::withToken($secret)
            ->withOptions(['verify' => app()->environment('production')])
            ->acceptJson()
            ->get("https://api.stripe.com/v1/checkout/sessions/{$validated['session_id']}");

        if (! $response->successful()) {
            return response()->json(['message' => 'Could not verify Stripe session.'], 502);
        }

        $session = $response->json();
        $paid = ($session['payment_status'] ?? null) === 'paid'
            && ($session['status'] ?? null) === 'complete';

        if (! $paid) {
            return response()->json(['paid' => false, 'message' => 'Payment is not complete.'], 402);
        }

        $metadata = $session['metadata'] ?? [];
        if (($metadata['user_uid'] ?? null) !== $validated['user_uid']) {
            return response()->json(['message' => 'Payment belongs to another account.'], 403);
        }

        $courseId = $metadata['course_id'] ?? null;
        if ($courseId && is_numeric($courseId)) {
            \App\Models\CourseEnrollment::updateOrCreate([
                'course_id' => (int) $courseId,
                'student_uid' => $validated['user_uid'],
            ], [
                'amount' => (int) ($session['amount_total'] ?? 0) / 100,
                'status' => 'paid',
            ]);
        }

        return response()->json([
            'paid' => true,
            'type' => $metadata['type'] ?? 'course',
            'course_id' => $metadata['course_id'] ?? null,
            'amount' => $session['amount_total'] ?? 0,
            'currency' => $session['currency'] ?? 'usd',
            'payment_intent' => $session['payment_intent'] ?? null,
        ]);
    }
}

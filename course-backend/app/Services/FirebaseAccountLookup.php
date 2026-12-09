<?php

namespace App\Services;

use Illuminate\Http\Client\ConnectionException;
use Illuminate\Support\Facades\Http;

class FirebaseAccountLookup
{
    /** @return array{uid: string, email: string, name: ?string}|null */
    public function verifiedAccount(?string $token): ?array
    {
        abort_if(! $token || strlen($token) > 8192, 401);
        try {
            $client = Http::acceptJson()->timeout(5);
            if (PHP_OS_FAMILY === 'Windows' && defined('CURLSSLOPT_NATIVE_CA')) {
                $client->withOptions(['curl' => [CURLOPT_SSL_OPTIONS => CURLSSLOPT_NATIVE_CA]]);
            }
            $account = $client->withQueryParameters(['key' => config('services.firebase.api_key')])
                ->post('https://identitytoolkit.googleapis.com/v1/accounts:lookup', ['idToken' => $token]);
        } catch (ConnectionException) {
            abort(503, 'Firebase Authentication is unavailable.');
        }

        abort_if($account->serverError(), 503, 'Firebase Authentication is unavailable.');
        abort_unless($account->successful(), 401);

        $uid = $account->json('users.0.localId');
        $email = $account->json('users.0.email');
        if (! is_string($uid) || $uid === '' || ! is_string($email) || $email === ''
            || $account->json('users.0.emailVerified') !== true) {
            return null;
        }

        $name = $account->json('users.0.displayName');

        return ['uid' => $uid, 'email' => strtolower($email), 'name' => is_string($name) ? $name : null];
    }
}

<?php

namespace App\Services;

use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

/**
 * One service-account key, several Google APIs.
 *
 * A Firebase project is a Google Cloud project, so the key already sitting in
 * storage/app/firebase-service-account.json authenticates every Google API the
 * project has enabled — not just messaging. What changes per API is the OAuth
 * scope asked for, so this class takes the scope and caches a token per scope.
 *
 * Used by FcmService (firebase.messaging) and TranslationService
 * (cloud-translation).
 */
class GoogleServiceAccount
{
    /** Path to the service-account JSON, or null if it is not installed. */
    public static function path(): ?string
    {
        // Explicit config first — this works before config:cache, and lets a
        // host keep the key outside the project directory.
        $path = config('services.fcm.service_account');
        if ($path && file_exists($path)) return $path;

        $default = storage_path('app/firebase-service-account.json');
        return file_exists($default) ? $default : null;
    }

    /** The whole decoded JSON, or null if missing or unreadable. */
    public static function credentials(): ?array
    {
        $path = self::path();
        if (! $path) return null;

        try {
            return json_decode(file_get_contents($path), true, 512, JSON_THROW_ON_ERROR);
        } catch (\Throwable $e) {
            Log::warning('Google service account: unreadable JSON — ' . $e->getMessage());
            return null;
        }
    }

    public static function projectId(): ?string
    {
        return self::credentials()['project_id'] ?? null;
    }

    /**
     * An OAuth2 access token for one scope, cached just under its hour of life.
     *
     * @param  string  $scope  Full scope URL, e.g.
     *                         https://www.googleapis.com/auth/cloud-translation
     */
    public static function token(string $scope): ?string
    {
        $key = 'google_sa_token:' . sha1($scope);

        try {
            $cached = Cache::get($key);
            if (is_string($cached) && $cached !== '') return $cached;
        } catch (\Throwable $e) {
            // The cache store is the database here. If it is down, mint a
            // fresh token rather than letting translation die with it.
            Log::warning('Google service account: cache unavailable — ' . $e->getMessage());
            return self::mintToken($scope);
        }

        $token = self::mintToken($scope);

        // Never cache a failure. Cache::remember would have stored the null,
        // so one minute of network trouble would disable every Google call
        // for the next hour.
        if ($token) {
            try {
                Cache::put($key, $token, 55 * 60);
            } catch (\Throwable $e) {
                Log::warning('Google service account: could not cache token — ' . $e->getMessage());
            }
        }

        return $token;
    }

    protected static function mintToken(string $scope): ?string
    {
        $sa = self::credentials();
        if (! $sa) {
            Log::warning('Google service account: JSON not found.');
            return null;
        }

        $now    = time();
        $header = self::b64u(json_encode(['alg' => 'RS256', 'typ' => 'JWT']));
        $claims = self::b64u(json_encode([
            'iss'   => $sa['client_email'] ?? '',
            'scope' => $scope,
            'aud'   => 'https://oauth2.googleapis.com/token',
            'iat'   => $now,
            'exp'   => $now + 3600,
        ]));

        $input = "$header.$claims";
        $key   = openssl_pkey_get_private($sa['private_key'] ?? '');
        if (! $key) {
            Log::warning('Google service account: private_key did not parse.');
            return null;
        }
        openssl_sign($input, $signature, $key, OPENSSL_ALGO_SHA256);
        $jwt = "$input." . self::b64u($signature);

        $resp = Http::asForm()->timeout(15)->post('https://oauth2.googleapis.com/token', [
            'grant_type' => 'urn:ietf:params:oauth:grant-type:jwt-bearer',
            'assertion'  => $jwt,
        ]);

        if (! $resp->successful()) {
            Log::warning("Google service account: token exchange failed for {$scope} — " . $resp->body());
            return null;
        }

        return $resp->json('access_token');
    }

    protected static function b64u(string $data): string
    {
        return rtrim(strtr(base64_encode($data), '+/', '-_'), '=');
    }
}

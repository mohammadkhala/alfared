<?php

namespace App\Services;

use App\Models\User;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

/**
 * Firebase Cloud Messaging — HTTP v1 API.
 *
 * Setup (one-time):
 *  1. Firebase Console → Project Settings → Service Accounts → Generate new private key
 *  2. Upload the downloaded JSON to storage/app/firebase-service-account.json
 *  3. Add to .env:
 *       FCM_PROJECT_ID=your-firebase-project-id
 *       FCM_SERVICE_ACCOUNT_PATH=/full/path/to/storage/app/firebase-service-account.json
 *
 * The class auto-generates & caches OAuth2 tokens (55-min TTL).
 */
class FcmService
{
    // ── Config helpers ────────────────────────────────────────────────────────
    //
    // The service-account key and the OAuth2 dance now live in
    // GoogleServiceAccount, because the same key also authenticates Cloud
    // Translation. This class keeps its own names so nothing calling it changes.

    protected static function serviceAccountPath(): ?string
    {
        return GoogleServiceAccount::path();
    }

    /** Reads project_id from the service account JSON — no config needed. */
    protected static function projectId(): ?string
    {
        return config('services.fcm.project_id') ?: GoogleServiceAccount::projectId();
    }

    // ── OAuth2 token ──────────────────────────────────────────────────────────

    protected static function getAccessToken(): ?string
    {
        return GoogleServiceAccount::token('https://www.googleapis.com/auth/firebase.messaging');
    }

    // ── Public API ────────────────────────────────────────────────────────────

    /**
     * Send a notification to a single user via their stored FCM token.
     */
    public static function sendToUser(User $user, string $title, string $body, array $data = []): bool
    {
        if (! $user->fcm_token) return false;
        return self::sendToTokens([$user->fcm_token], $title, $body, $data);
    }

    /**
     * Send to an array of FCM device tokens (v1 API — one request per token).
     */
    public static function sendToTokens(array $tokens, string $title, string $body, array $data = []): bool
    {
        $projectId = self::projectId();
        if (! $projectId) {
            Log::info('FCM: FCM_PROJECT_ID not configured — notification skipped.');
            return false;
        }

        $token = self::getAccessToken();
        if (! $token) {
            Log::warning('FCM: could not obtain OAuth2 access token.');
            return false;
        }

        $tokens = array_values(array_filter($tokens));
        if (empty($tokens)) return false;

        $endpoint = "https://fcm.googleapis.com/v1/projects/{$projectId}/messages:send";
        $success  = false;

        foreach ($tokens as $deviceToken) {
            try {
                $payload = [
                    'message' => [
                        'token'        => $deviceToken,
                        'notification' => [
                            'title' => $title,
                            'body'  => $body,
                        ],
                        // data fields MUST all be strings
                        'data' => array_map('strval', array_merge(
                            ['title' => $title, 'body' => $body],
                            $data
                        )),
                        'android' => [
                            'priority'     => 'high',
                            'notification' => [
                                'sound'      => 'default',
                                'channel_id' => 'orders_channel',
                            ],
                        ],
                        'apns' => [
                            'headers' => ['apns-priority' => '10'],
                            'payload' => [
                                'aps' => ['sound' => 'default', 'badge' => 1],
                            ],
                        ],
                    ],
                ];

                $resp = Http::withToken($token)
                    ->timeout(10)
                    ->post($endpoint, $payload);

                if ($resp->successful()) {
                    $success = true;
                } else {
                    Log::warning("FCM v1 failed for token …{$deviceToken}: " . $resp->body());
                    // Auto-clean stale/unregistered tokens from the database
                    $errorCode = $resp->json('error.details.0.errorCode') ?? '';
                    if (in_array($errorCode, ['UNREGISTERED', 'INVALID_ARGUMENT'])) {
                        \App\Models\User::where('fcm_token', $deviceToken)
                            ->update(['fcm_token' => null, 'device_type' => null]);
                        Log::info("FCM: cleared stale token for errorCode={$errorCode}");
                    }
                }
            } catch (\Throwable $e) {
                Log::warning('FCM v1 exception: ' . $e->getMessage());
            }
        }

        return $success;
    }
}

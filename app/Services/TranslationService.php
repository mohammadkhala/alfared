<?php

namespace App\Services;

use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

/**
 * Machine translation.
 *
 * Primary: Google Cloud Translation, authenticated with the project's own
 * service account — the same key that sends the push notifications, since a
 * Firebase project is a Google Cloud project. Fallback: MyMemory.
 *
 * This used to call an undocumented translate.googleapis.com endpoint with no
 * key at all. It worked by Google's tolerance rather than by right, and in
 * December 2026 it began answering 429 to everything, which took the whole
 * feature down and left MyMemory — whose free daily quota is counted per IP —
 * carrying the load until it ran out too.
 */
class TranslationService
{
    protected const SCOPE = 'https://www.googleapis.com/auth/cloud-translation';
    protected const ENDPOINT = 'https://translation.googleapis.com/language/translate/v2';

    // MyMemory fallback
    protected string $myMemoryEndpoint = 'https://api.mymemory.translated.net/get';

    /** The reason the last call failed, for callers that report to a human. */
    protected string $lastError = '';

    public function lastError(): string
    {
        return $this->lastError;
    }

    public function translate(string $text, string $from = 'ar', string $to = 'en'): string
    {
        $text = trim($text);
        if ($text === '') return '';

        if (mb_strlen($text) > 4000) {
            return $this->translateChunked($text, $from, $to);
        }

        $google = $this->callGoogle([$text], $from, $to);
        if ($google !== []) return $google[0];

        return $this->callMyMemory($text, $from, $to);
    }

    /**
     * Translates many short strings in one request — thousands of place names
     * one-by-one would take far too long. Cloud Translation accepts repeated
     * `q` parameters and answers in the same order, so unlike the newline
     * trick this used to use, the rows cannot shift onto each other.
     *
     * @param  array<int,string>  $texts
     * @return array<int,string>  same order as $texts
     */
    public function translateBatch(array $texts, string $from = 'ar', string $to = 'en'): array
    {
        if (empty($texts)) return [];

        $clean = array_map(fn ($t) => trim((string) $t), $texts);

        // The API caps one request at 128 segments.
        $out = [];
        foreach (array_chunk($clean, 100, true) as $chunk) {
            $result = $this->callGoogle(array_values($chunk), $from, $to);

            if (count($result) === count($chunk)) {
                $out += array_combine(array_keys($chunk), $result);
                continue;
            }

            // Partial or failed batch — never guess at the alignment.
            foreach ($chunk as $i => $one) {
                $out[$i] = $this->translate($one, $from, $to);
            }
        }

        ksort($out);
        return array_values($out);
    }

    public function translateHtml(string $html, string $from = 'ar', string $to = 'en'): string
    {
        $plain = trim(strip_tags($html));
        if ($plain === '') return '';
        $translated = $this->translate($plain, $from, $to);
        return $translated !== '' ? '<p>' . htmlspecialchars($translated, ENT_QUOTES, 'UTF-8') . '</p>' : '';
    }

    // ── Google Cloud Translation ─────────────────────────────────────────────

    /**
     * @param  array<int,string>  $texts
     * @return array<int,string>  empty on failure — never a partial list
     */
    protected function callGoogle(array $texts, string $from, string $to): array
    {
        $token = GoogleServiceAccount::token(self::SCOPE);
        if (! $token) {
            $this->lastError = 'تعذّر الحصول على إذن من Google (حساب الخدمة).';
            return [];
        }

        try {
            $response = Http::withToken($token)
                ->timeout(20)
                ->asJson()
                ->post(self::ENDPOINT, [
                    'q'      => $texts,
                    'source' => $from,
                    'target' => $to,
                    'format' => 'text',
                ]);

            if (! $response->successful()) {
                $this->lastError = $this->describe($response->status(), $response->body());
                Log::warning("Cloud Translation ({$from}→{$to}) HTTP {$response->status()}: " . $response->body());
                return [];
            }

            $rows = $response->json('data.translations') ?? [];
            if (count($rows) !== count($texts)) {
                $this->lastError = 'ردّت Google بعدد نتائج مختلف عمّا أُرسل.';
                return [];
            }

            // The API escapes HTML entities even in text format.
            return array_map(
                fn ($r) => html_entity_decode($r['translatedText'] ?? '', ENT_QUOTES, 'UTF-8'),
                $rows,
            );
        } catch (\Throwable $e) {
            $this->lastError = 'تعذّر الوصول إلى خدمة Google: ' . $e->getMessage();
            Log::warning("Cloud Translation ({$from}→{$to}): " . $e->getMessage());
            return [];
        }
    }

    /** Turns an HTTP failure into something a shop owner can act on. */
    protected function describe(int $status, string $body): string
    {
        // Cloud Translation reports an exhausted quota as 403, not 429, and the
        // only thing separating it from a genuinely unauthorised key is the
        // `reason` field. Reading it matters: "raise the quota or wait for
        // midnight" and "the service account cannot translate" need completely
        // different actions, and the generic 403 message used to claim the
        // second whenever the first happened.
        $reason = (string) (json_decode($body, true)['error']['errors'][0]['reason'] ?? '');
        $isQuota = $status === 429
            || in_array($reason, ['dailyLimitExceeded', 'rateLimitExceeded', 'userRateLimitExceeded', 'quotaExceeded'], true)
            || str_contains($body, 'RESOURCE_EXHAUSTED');

        return match (true) {
            $isQuota && $reason === 'dailyLimitExceeded'
                => 'استُهلكت حصة الأحرف اليومية — انتظر حتى منتصف الليل بتوقيت المحيط الهادي أو ارفع الحصة من Google Cloud.',
            // Which quota ran out decides whether waiting helps: a per-minute
            // rate limit clears in seconds, a daily one not until the reset.
            // Carrying Google's own reason avoids a trip to the log file.
            $isQuota => 'تجاوزت الحصة المسموحة — حاول بعد قليل'
                . ($reason !== '' ? " ({$reason})." : " (HTTP {$status})."),
            $status === 403 && str_contains($body, 'SERVICE_DISABLED')
                => 'خدمة الترجمة غير مفعّلة على مشروع Google.',
            $status === 403 && str_contains($body, 'billing')
                => 'الفوترة غير مفعّلة على مشروع Google.',
            $status === 403 => 'حساب الخدمة لا يملك صلاحية الترجمة'
                . ($reason !== '' ? " ({$reason})." : '.'),
            $status === 400 => 'طلب غير صالح — تحقّق من رموز اللغات.',
            $status >= 500  => 'خدمة Google متوقفة مؤقتاً.',
            default         => "فشل غير متوقع (HTTP {$status})"
                . ($reason !== '' ? " — {$reason}." : '.'),
        };
    }

    // ── MyMemory fallback ────────────────────────────────────────────────────

    protected function callMyMemory(string $text, string $from, string $to): string
    {
        // MyMemory max ~500 chars per call
        if (mb_strlen($text) > 450) return '';

        try {
            $params = [
                'q'        => $text,
                'langpair' => "{$from}|{$to}",
            ];
            // A contact address raises the free daily allowance. Read through
            // config, not env(): env() returns null once config is cached, so
            // the address would silently never be sent on production.
            $email = config('services.translate.mymemory_email');
            if ($email) $params['de'] = $email;

            $response = Http::timeout(12)->get($this->myMemoryEndpoint, $params);

            if ($response->successful()) {
                $data   = $response->json();
                $status = $data['responseStatus'] ?? 0;
                if ($status === 200 || $status === '200') {
                    return $data['responseData']['translatedText'] ?? '';
                }
                $this->lastError = 'البديل MyMemory ردّ: ' . ($data['responseDetails'] ?? 'خطأ غير معروف');
            }
        } catch (\Throwable $e) {
            Log::warning("MyMemory ({$from}→{$to}): " . $e->getMessage());
        }

        return '';
    }

    // ── Chunked for long text ────────────────────────────────────────────────

    protected function translateChunked(string $text, string $from, string $to): string
    {
        $sentences = preg_split('/(?<=[.!?\n])\s*/u', $text, -1, PREG_SPLIT_NO_EMPTY);
        $chunks    = [];
        $current   = '';

        foreach ($sentences as $sentence) {
            if (mb_strlen($current) + mb_strlen($sentence) < 4000) {
                $current .= ($current ? ' ' : '') . $sentence;
            } else {
                if ($current !== '') $chunks[] = $current;
                $current = $sentence;
            }
        }
        if ($current !== '') $chunks[] = $current;

        $translated = [];
        foreach ($chunks as $chunk) {
            $google = $this->callGoogle([$chunk], $from, $to);
            $result = $google !== [] ? $google[0] : $this->callMyMemory($chunk, $from, $to);
            if ($result === '') return '';
            $translated[] = $result;
        }

        return implode(' ', $translated);
    }
}

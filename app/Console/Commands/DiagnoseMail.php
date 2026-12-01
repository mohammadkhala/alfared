<?php

namespace App\Console\Commands;

use App\Mail\EmailVerificationCodeMail;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\Mail;

/**
 * Explains *why* mail fails, instead of the generic message the
 * registration form shows. Checks the effective config, raw TCP reach to
 * the SMTP host, then a real send of the verification mailable, printing
 * the whole exception chain. Shared hosting disables shell_exec/tinker,
 * so this has to be self-contained.
 */
class DiagnoseMail extends Command
{
    protected $signature = 'mail:diagnose {email? : عنوان لإرسال رسالة اختبار إليه}';

    protected $description = 'تشخيص إعدادات البريد وسبب فشل إرسال رمز التأكيد';

    public function handle(): int
    {
        $mailer = config('mail.default');
        $smtp   = config('mail.mailers.smtp');

        $this->components->twoColumnDetail('<fg=gray>المزوّد (MAIL_MAILER)</>', $mailer);
        $this->components->twoColumnDetail('<fg=gray>الخادم</>', ($smtp['host'] ?? '—').':'.($smtp['port'] ?? '—'));
        $this->components->twoColumnDetail('<fg=gray>التشفير</>', $smtp['scheme'] ?? $smtp['encryption'] ?? 'غير محدد');
        $this->components->twoColumnDetail('<fg=gray>المستخدم</>', $smtp['username'] ?: '<fg=red>فارغ</>');
        $this->components->twoColumnDetail('<fg=gray>المرسِل</>', config('mail.from.address').' ('.config('mail.from.name').')');
        $this->newLine();

        // ── The dotenv interpolation trap ────────────────────────────────
        // phpdotenv expands ${...} in unquoted and double-quoted values, so
        // a password containing $ or { silently arrives truncated/mangled.
        $password = (string) ($smtp['password'] ?? '');
        $this->components->twoColumnDetail(
            '<fg=gray>كلمة المرور</>',
            $password === ''
                ? '<fg=red>فارغة — لم تُقرأ من .env</>'
                : 'طولها '.mb_strlen($password).' حرفاً'
        );

        if (str_contains($password, '$') || str_contains($password, '{') || str_contains($password, '}')) {
            $this->newLine();
            $this->warn('⚠ كلمة المرور تحتوي $ أو { أو } — ضعها بين علامتَي تنصيص مفردة في .env:');
            $this->line("   MAIL_PASSWORD='كلمة-المرور-كما-هي'");
            $this->line('   التنصيص المزدوج أو بلا تنصيص يجعل Laravel يفسّر ${...} كمتغيّر فيفسدها.');
        }

        $this->newLine();

        if ($mailer === 'log') {
            $this->warn('MAIL_MAILER=log — لا يُرسل شيئاً فعلياً، الرسائل تُكتب في storage/logs.');
            return self::SUCCESS;
        }

        // ── Can we even reach the SMTP port? ─────────────────────────────
        if ($mailer === 'smtp' && ! empty($smtp['host'])) {
            $this->info('فحص الاتصال بالخادم ...');
            $started = microtime(true);
            $socket  = @fsockopen($smtp['host'], (int) $smtp['port'], $errno, $errstr, 10);

            if (! $socket) {
                $this->error("✗ تعذّر الوصول إلى {$smtp['host']}:{$smtp['port']} — [{$errno}] {$errstr}");
                $this->line('  السبب عادةً: المنفذ مغلق من المستضيف، أو المنفذ/الخادم خطأ في .env.');
                return self::FAILURE;
            }

            // Port 465 is implicit TLS: nothing readable arrives before the
            // handshake, so reading a banner there just burns the timeout.
            $implicitTls = (int) $smtp['port'] === 465;
            $greeting    = '';

            if (! $implicitTls) {
                stream_set_timeout($socket, 10);
                $greeting = trim((string) fgets($socket, 512));
            }
            fclose($socket);

            $ms = (int) ((microtime(true) - $started) * 1000);
            $this->line("✓ الاتصال نجح ({$ms} مللي ثانية)");
            $this->line('  ترحيب الخادم: '.($greeting ?: ($implicitTls ? '<منفذ TLS مباشر — لا ترحيب قبل التفاوض>' : '<لا رد>')));
            $this->newLine();
        }

        // ── A real send of the real mailable ────────────────────────────
        $to = $this->argument('email') ?: config('mail.from.address');
        $this->info("إرسال رسالة رمز تأكيد فعلية إلى {$to} ...");

        try {
            Mail::to($to)->send(new EmailVerificationCodeMail('123456', 'اختبار'));
        } catch (\Throwable $e) {
            $this->newLine();
            $this->error('✗ فشل الإرسال — هذا هو الخطأ الحقيقي:');

            for ($i = 0, $ex = $e; $ex !== null; $ex = $ex->getPrevious(), $i++) {
                $this->line(str_repeat('  ', $i).'• '.get_class($ex));
                $this->line(str_repeat('  ', $i).'  '.$ex->getMessage());
            }

            $this->newLine();
            $this->line('<fg=gray>'.$e->getFile().':'.$e->getLine().'</>');

            return self::FAILURE;
        }

        $this->newLine();
        $this->info('✓ تم الإرسال بلا أخطاء. افحص صندوق الوارد ومجلد السبام.');
        $this->line('إذا كان التسجيل لا يزال يفشل، فالمشكلة ليست في SMTP — أرسل لي آخر سطور storage/logs/laravel.log.');

        return self::SUCCESS;
    }
}

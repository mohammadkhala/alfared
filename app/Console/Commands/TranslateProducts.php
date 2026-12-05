<?php

namespace App\Console\Commands;

use App\Models\Product;
use App\Services\TranslationService;
use Illuminate\Console\Command;

/**
 * Backfills the English and Hebrew product text the app falls back from.
 *
 * The API already sends name/name_en/name_he on every product and the app
 * picks per locale, so a product that reads Arabic in the English app is a
 * data gap, not a code bug — nothing has to be rebuilt or redeployed to the
 * stores, the rows just have to be filled in.
 *
 * Only empty fields are touched unless --all is given, so this is safe to
 * re-run and will never overwrite a translation somebody corrected by hand.
 */
class TranslateProducts extends Command
{
    protected $signature = 'products:translate
        {--ids=         : Comma-separated product ids, instead of scanning for gaps}
        {--all          : Retranslate fields that already have a value}
        {--descriptions : Also translate the long description (many times the characters)}
        {--limit=0      : Stop after this many products (0 = no limit)}
        {--max-chars=20000 : Give up before sending more than this many source characters}
        {--dry-run      : List what would be translated and send nothing}';

    protected $description = 'Fill in missing product name/description translations (en, he).';

    public function handle(TranslationService $translator): int
    {
        // Each source string is billed once per target language, and the
        // project has a hard per-day character quota — so the budget is
        // counted in source characters times the two targets.
        $maxChars = max(0, (int) $this->option('max-chars'));
        $limit    = max(0, (int) $this->option('limit'));
        $force    = (bool) $this->option('all');
        $dry      = (bool) $this->option('dry-run');

        $fields = [
            'name'              => ['ar' => 'name_ar',           'en' => 'name_en',              'he' => 'name_he'],
            'short_description' => ['ar' => 'short_description', 'en' => 'short_description_en', 'he' => 'short_description_he'],
        ];
        if ($this->option('descriptions')) {
            $fields['description'] = ['ar' => 'description_ar', 'en' => 'description_en', 'he' => 'description_he'];
        }

        $query = Product::query();

        if ($ids = trim((string) $this->option('ids'))) {
            $query->whereIn('id', array_filter(array_map('intval', explode(',', $ids))));
        } elseif (! $force) {
            // Anything with at least one gap in any field we are filling.
            $query->where(function ($q) use ($fields) {
                foreach ($fields as $cols) {
                    foreach (['en', 'he'] as $lang) {
                        $q->orWhere(fn ($w) => $w
                            ->whereNotNull($cols['ar'])->where($cols['ar'], '!=', '')
                            ->where(fn ($e) => $e->whereNull($cols[$lang])->orWhere($cols[$lang], '=', '')));
                    }
                }
            });
        }

        $products = $query->orderBy('id')->get();
        if ($limit > 0) {
            $products = $products->take($limit);
        }

        if ($products->isEmpty()) {
            $this->info('Nothing to translate — every product already has its en/he text.');
            return self::SUCCESS;
        }

        $this->line(sprintf('%d product(s) to process.%s', $products->count(), $dry ? '  [dry run]' : ''));

        $used = 0; $done = 0; $failed = 0; $skipped = 0;
        $stopped = false; $quotaHit = false;

        foreach ($products as $product) {
            $updates = [];

            foreach ($fields as $label => $cols) {
                $source = trim(strip_tags((string) ($product->{$cols['ar']} ?? '')));
                if ($source === '') continue;

                foreach (['en', 'he'] as $lang) {
                    $existing = trim((string) ($product->{$cols[$lang]} ?? ''));
                    if ($existing !== '' && ! $force) continue;

                    if ($maxChars > 0 && $used + mb_strlen($source) > $maxChars) {
                        $stopped = true;
                        break 3;
                    }

                    if ($dry) {
                        $this->line(sprintf('  #%d %s → %s  (%d chars)', $product->id, $label, $lang, mb_strlen($source)));
                        $used += mb_strlen($source);
                        continue;
                    }

                    $out = $translator->translate($source, 'ar', $lang);
                    $used += mb_strlen($source);

                    // A name like "BLEU DE CHANEL" or "TOASTER" comes back
                    // unchanged because it is already Latin. That is a correct
                    // answer, not a failure, and it is stored like any other:
                    // leaving the column empty looked tidier but made the row
                    // a permanent gap, re-sent to Google on every future run,
                    // so the command could never finish with nothing to do.
                    if ($out === $source) {
                        $skipped++;
                    }

                    if ($out === '') {
                        $failed++;
                        $error = $translator->lastError() ?: 'no translation returned';
                        $this->warn(sprintf('  #%d %s → %s failed: %s', $product->id, $label, $lang, $error));

                        // Once the quota is gone every remaining call fails the
                        // same way, so grinding through the rest of the catalogue
                        // only wastes minutes. Save what is done and stop.
                        if (str_contains($error, 'الحصة')) {
                            $quotaHit = true;
                            break 3;
                        }
                        continue;
                    }

                    // description is a rich-text column on the website, the
                    // other two are plain — match what each already holds.
                    $updates[$cols[$lang]] = $label === 'description'
                        ? '<p>' . htmlspecialchars($out, ENT_QUOTES) . '</p>'
                        : $out;
                }
            }

            if ($updates && ! $dry) {
                // withoutEvents: saving a product dispatches TranslateProductJob,
                // which would translate the same rows all over again.
                Product::withoutEvents(fn () => Product::where('id', $product->id)->update($updates));
                $done++;
                $this->info(sprintf('  #%d %s ← %s', $product->id,
                    mb_substr((string) $product->name_ar, 0, 40), implode(', ', array_keys($updates))));
            }
        }

        $this->newLine();
        $this->line(sprintf('%s%d product(s) updated, %d field(s) failed, %d already Latin (stored as-is), %d characters billed.',
            $dry ? '[dry run] ' : '', $done, $failed, $skipped, $used));

        if ($quotaHit) {
            $this->warn('Stopped: the Google quota is used up. What is above is saved — re-run once it resets.');
        } elseif ($stopped) {
            $this->warn('Stopped at the --max-chars budget. Re-run to continue where this left off.');
        }

        // A quota stop is not a failure of the run: everything up to it was
        // written, and re-running later finishes the rest.
        return $failed > 0 && $done === 0 ? self::FAILURE : self::SUCCESS;
    }
}

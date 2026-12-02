<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

/**
 * One phrase in the orange scrolling strip under the hero, editable from
 * the admin panel. Text carries ar/he/en and falls back to Arabic so a
 * half-translated item still renders.
 */
class MarqueeItem extends Model
{
    protected $guarded = [];

    protected $casts = [
        'is_active'  => 'boolean',
        'sort_order' => 'integer',
    ];

    public function scopeActive($q)
    {
        return $q->where('is_active', true)->orderBy('sort_order')->orderBy('id');
    }

    /** The phrase in the active locale, falling back to Arabic. */
    public function text(): string
    {
        $locale = app()->getLocale();

        return (string) (
            $this->{"text_{$locale}"}
            ?: $this->text_ar
            ?: ''
        );
    }
}

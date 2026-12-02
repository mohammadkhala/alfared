<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('marquee_items', function (Blueprint $table) {
            $table->id();
            $table->string('text_ar');
            $table->string('text_he')->nullable();
            $table->string('text_en')->nullable();
            $table->boolean('is_active')->default(true);
            $table->unsignedInteger('sort_order')->default(0);
            $table->timestamps();
        });

        // Seed with exactly what the strip shows today, so switching it over
        // to the database changes nothing visible until an admin edits it.
        $now  = now();
        $rows = [
            ['منتجات أصيلة 100%',      'מוצרים מקוריים 100%',   '100% Authentic Products'],
            ['توصيل لفلسطين والداخل',  'משלוח לפלסטין והפנים',  'Delivery to Palestine & Interior'],
            ['دفع عند الاستلام',       'תשלום עם קבלה',         'Cash on Delivery'],
            ['أكثر من 5,000 منتج',     '+5,000 מוצרים',         '5,000+ Products'],
            ['الخليل — واد أبو كتيلة', 'חברון — ואד אבו כתילה', 'Hebron — Wad Abu Katila'],
            ['الماركات التي نحملها',   'המותגים שאנו נושאים',   'Brands We Carry'],
            ['✓ شحن مجاني فوق 200 ₪',  '✓ משלוח חינם מעל 200 ₪', '✓ Free shipping over 200 ₪'],
        ];

        DB::table('marquee_items')->insert(
            collect($rows)->map(fn ($r, $i) => [
                'text_ar'    => $r[0],
                'text_he'    => $r[1],
                'text_en'    => $r[2],
                'is_active'  => true,
                'sort_order' => $i,
                'created_at' => $now,
                'updated_at' => $now,
            ])->all()
        );
    }

    public function down(): void
    {
        Schema::dropIfExists('marquee_items');
    }
};

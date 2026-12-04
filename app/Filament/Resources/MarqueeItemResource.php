<?php

namespace App\Filament\Resources;

use App\Filament\Resources\MarqueeItemResource\Pages;
use App\Models\MarqueeItem;
use Filament\Forms;
use Filament\Forms\Form;
use Filament\Resources\Resource;
use Filament\Tables;
use Filament\Tables\Table;

class MarqueeItemResource extends Resource
{
    protected static ?string $model = MarqueeItem::class;
    protected static ?string $navigationIcon   = 'heroicon-o-megaphone';
    protected static ?string $navigationLabel  = 'الشريط المتحرك';
    protected static ?string $modelLabel       = 'عبارة';
    protected static ?string $pluralModelLabel = 'عبارات الشريط المتحرك';
    protected static ?string $navigationGroup  = 'التسويق';
    protected static ?int    $navigationSort   = 1;

    public static function form(Form $form): Form
    {
        return $form->schema([
            Forms\Components\Section::make('العبارة')
                ->description('تظهر في الشريط البرتقالي المتحرك أسفل السلايدر في الصفحة الرئيسية.')
                ->schema([
                    Forms\Components\TextInput::make('text_ar')->label('🇸🇦 العربية')
                        ->required()->maxLength(120)
                        ->placeholder('منتجات أصيلة 100%')
                        ->columnSpanFull(),
                    Forms\Components\TextInput::make('text_he')->label('🇮🇱 العبرية')
                        ->maxLength(120)
                        ->helperText('يُترك فارغاً → تظهر العبارة العربية.'),
                    Forms\Components\TextInput::make('text_en')->label('🇬🇧 الإنجليزية')
                        ->maxLength(120)
                        ->helperText('يُترك فارغاً → تظهر العبارة العربية.'),

                    // ── زر الترجمة التلقائية ─────────────────────────
                    Forms\Components\Actions::make([
                        Forms\Components\Actions\Action::make('auto_translate_marquee')
                            ->label('🌐 ترجم تلقائياً ← إنجليزي + عبري')
                            ->color('info')
                            ->icon('heroicon-o-language')
                            ->requiresConfirmation()
                            ->modalHeading('ترجمة العبارة')
                            ->modalDescription('سيتم ترجمة العبارة العربية إلى الإنجليزية والعبرية.')
                            ->modalSubmitActionLabel('ترجم الآن')
                            ->action(function (Forms\Get $get, Forms\Set $set) {
                                $translator = app(\App\Services\TranslationService::class);
                                $textAr = trim($get('text_ar') ?? '');
                                if ($textAr === '') return;

                                $errors = [];

                                $en = $translator->translate($textAr, 'ar', 'en');
                                if ($en) $set('text_en', mb_substr($en, 0, 120));
                                else     $errors[] = 'الإنجليزية';

                                $he = $translator->translate($textAr, 'ar', 'he');
                                if ($he) $set('text_he', mb_substr($he, 0, 120));
                                else     $errors[] = 'العبرية';

                                if (empty($errors)) {
                                    \Filament\Notifications\Notification::make()
                                        ->title('تمت الترجمة بنجاح ✅')
                                        ->success()->duration(5000)->send();
                                } else {
                                    \Filament\Notifications\Notification::make()
                                        ->title('فشل: ' . implode('، ', $errors))
                                    ->body($translator->lastError())
                                        ->warning()->duration(7000)->send();
                                }
                            })
                            ->visible(fn (Forms\Get $get) => filled(trim($get('text_ar') ?? ''))),
                    ])->columnSpanFull(),
                ])->columns(2),

            Forms\Components\Section::make('الإعدادات')->schema([
                Forms\Components\Grid::make(2)->schema([
                    Forms\Components\Toggle::make('is_active')->label('مفعّلة')->default(true)
                        ->helperText('إيقاف كل العبارات يخفي الشريط من الموقع.'),
                    Forms\Components\TextInput::make('sort_order')->label('الترتيب')
                        ->numeric()->default(0)->helperText('الأصغر يظهر أولاً.'),
                ]),
            ]),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->reorderable('sort_order')
            ->defaultSort('sort_order')
            ->columns([
                Tables\Columns\TextColumn::make('text_ar')->label('العربية')->searchable()->limit(50),
                Tables\Columns\TextColumn::make('text_he')->label('العبرية')->limit(40)->toggleable()
                    ->placeholder('—'),
                Tables\Columns\TextColumn::make('text_en')->label('الإنجليزية')->limit(40)->toggleable()
                    ->placeholder('—'),
                Tables\Columns\IconColumn::make('is_active')->label('مفعّلة')->boolean(),
                Tables\Columns\TextColumn::make('sort_order')->label('الترتيب')->sortable(),
            ])
            ->actions([
                Tables\Actions\EditAction::make()->label('تعديل'),
                Tables\Actions\DeleteAction::make()->label('حذف'),
            ])
            ->bulkActions([
                Tables\Actions\BulkActionGroup::make([
                    Tables\Actions\DeleteBulkAction::make(),
                    Tables\Actions\BulkAction::make('activate')->label('تفعيل')
                        ->icon('heroicon-o-eye')
                        ->action(fn ($records) => $records->each->update(['is_active' => true]))
                        ->deselectRecordsAfterCompletion(),
                    Tables\Actions\BulkAction::make('deactivate')->label('إيقاف')
                        ->icon('heroicon-o-eye-slash')
                        ->action(fn ($records) => $records->each->update(['is_active' => false]))
                        ->deselectRecordsAfterCompletion(),
                ]),
            ])
            ->emptyStateHeading('لا توجد عبارات')
            ->emptyStateDescription('أضف عبارات لتظهر في الشريط المتحرك، أو اتركه فارغاً ليختفي الشريط.');
    }

    public static function getPages(): array
    {
        return [
            'index'  => Pages\ListMarqueeItems::route('/'),
            'create' => Pages\CreateMarqueeItem::route('/create'),
            'edit'   => Pages\EditMarqueeItem::route('/{record}/edit'),
        ];
    }
}

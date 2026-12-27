<?php

namespace App\Filament\Resources\ArrivalWindows;

use App\Filament\Resources\ArrivalWindows\Pages\ManageArrivalWindows;
use App\Models\ArrivalWindow;
use BackedEnum;
use Filament\Actions\Action;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Resources\Resource;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;

class ArrivalWindowResource extends Resource
{
    protected static ?string $model = ArrivalWindow::class;

    protected static ?string $modelLabel = 'نافذة وصول';

    protected static ?string $pluralModelLabel = 'نوافذ الوصول';

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedClock;

    public static function table(Table $table): Table
    {
        return $table->defaultSort('date')->columns([
            TextColumn::make('date')->label('اليوم')->sortable(),
            TextColumn::make('offering.doctor.name')->label('الطبيب')->searchable(),
            TextColumn::make('offering.service')->label('الخدمة'),
            TextColumn::make('offering.branch')->label('الفرع'),
            TextColumn::make('starts_at')->label('من')->time('H:i'),
            TextColumn::make('ends_at')->label('إلى')->time('H:i'),
            TextColumn::make('capacity')->label('السعة'),
            TextColumn::make('active_appointments_count')->counts('activeAppointments')->label('المحجوز'),
            IconColumn::make('published')->boolean()->label('منشور'),
        ])->recordActions([
            Action::make('changeCapacity')->label('تعديل')->modalHeading('السعة والنشر')
                ->fillForm(fn (ArrivalWindow $record) => $record->only('capacity', 'published'))
                ->schema([
                    TextInput::make('capacity')->label('عدد المقاعد')->integer()->minValue(1)->maxValue(500)->required(),
                    Toggle::make('published')->label('إظهار اليوم للمرضى'),
                ])
                ->action(fn (ArrivalWindow $record, array $data) => $record->changeCapacity($data['capacity'], $data['published'])),
        ]);
    }

    public static function getPages(): array
    {
        return ['index' => ManageArrivalWindows::route('/')];
    }
}

<?php

namespace App\Filament\Resources\Appointments;

use App\Filament\Resources\Appointments\Pages\ManageAppointments;
use App\Models\Appointment;
use BackedEnum;
use Filament\Resources\Resource;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\Filter;
use Filament\Tables\Table;

class AppointmentResource extends Resource
{
    protected static ?string $model = Appointment::class;

    protected static ?string $modelLabel = 'موعد';

    protected static ?string $pluralModelLabel = 'المواعيد';

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedCalendarDays;

    public static function table(Table $table): Table
    {
        return $table->defaultSort('id', 'desc')->poll('10s')
            ->columns([
                TextColumn::make('id')->label('الرقم')->searchable(),
                TextColumn::make('user.name')->label('المريض')->searchable(),
                TextColumn::make('window.offering.doctor.name')->label('الطبيب')->searchable(),
                TextColumn::make('window.offering.service')->label('الخدمة'),
                TextColumn::make('window.date')->label('تاريخ الوصول'),
                TextColumn::make('price_yer')->label('في المنشأة')->numeric()->suffix(' ر.ي'),
                TextColumn::make('status')->label('الحالة')->badge()
                    ->state(fn (Appointment $record) => $record->cancelled_at ? 'ملغى' : 'مؤكد')
                    ->color(fn (string $state) => $state === 'مؤكد' ? 'success' : 'gray'),
            ])->filters([
                Filter::make('confirmed')->label('المؤكدة فقط')->query(fn ($query) => $query->whereNull('cancelled_at')),
            ]);
    }

    public static function getPages(): array
    {
        return ['index' => ManageAppointments::route('/')];
    }
}

<?php

namespace App\Models;

use App\Services\BookingRules;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class ArrivalWindow extends Model
{
    protected $fillable = ['offering_id', 'date', 'starts_at', 'ends_at', 'capacity', 'published'];

    public function offering()
    {
        return $this->belongsTo(Offering::class);
    }

    public function appointments()
    {
        return $this->hasMany(Appointment::class);
    }

    public function activeAppointments()
    {
        return $this->appointments()->whereNull('cancelled_at');
    }

    public function startTime(): Carbon
    {
        return Carbon::parse($this->date.' '.$this->starts_at, 'Asia/Aden');
    }

    public function open(): bool
    {
        return BookingRules::canBook($this->published, $this->startTime(), now());
    }

    public function changeCapacity(int $capacity, bool $published): void
    {
        DB::transaction(function () use ($capacity, $published) {
            $window = self::lockForUpdate()->findOrFail($this->id);
            if ($capacity < max(1, $window->activeAppointments()->count())) {
                throw ValidationException::withMessages(['capacity' => 'السعة أقل من الحجوزات المؤكدة']);
            }
            $window->update(compact('capacity', 'published'));
        });
    }
}

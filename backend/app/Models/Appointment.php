<?php

namespace App\Models;

use App\Services\BookingRules;
use Illuminate\Database\Eloquent\Model;

class Appointment extends Model
{
    protected $fillable = ['arrival_window_id', 'price_yer', 'request_id'];

    public function window()
    {
        return $this->belongsTo(ArrivalWindow::class, 'arrival_window_id');
    }

    public function user()
    {
        return $this->belongsTo(User::class);
    }

    public function canCancel(): bool
    {
        return BookingRules::canCancel($this->cancelled_at !== null, $this->window->startTime(), now());
    }
}

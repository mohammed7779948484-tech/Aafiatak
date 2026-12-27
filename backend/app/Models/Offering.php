<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Offering extends Model
{
    protected $fillable = ['doctor_id', 'service', 'branch', 'price_yer'];

    public function doctor()
    {
        return $this->belongsTo(Doctor::class);
    }

    public function windows()
    {
        return $this->hasMany(ArrivalWindow::class);
    }
}

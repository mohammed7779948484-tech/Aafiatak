<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class AppointmentResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $window = $this->window;
        $offering = $window->offering;

        return [
            'id' => $this->id,
            'doctor' => $offering->doctor->name,
            'service' => $offering->service,
            'branch' => $offering->branch,
            'date' => $window->date,
            'start' => substr($window->starts_at, 0, 5),
            'end' => substr($window->ends_at, 0, 5),
            'price_yer' => $this->price_yer,
            'payment_mode' => $this->payment_mode,
            'status' => $this->cancelled_at ? 'cancelled' : 'confirmed',
            'can_cancel' => $this->canCancel(),
        ];
    }
}

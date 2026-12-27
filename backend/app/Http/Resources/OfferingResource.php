<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class OfferingResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'doctor' => $this->doctor->name,
            'specialty' => $this->doctor->specialty,
            'service' => $this->service,
            'branch' => $this->branch,
            'price_yer' => $this->price_yer,
            'payment_mode' => 'PAY_AT_FACILITY',
        ];
    }
}

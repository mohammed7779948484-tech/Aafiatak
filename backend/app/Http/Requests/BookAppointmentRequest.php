<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class BookAppointmentRequest extends FormRequest
{
    protected function prepareForValidation(): void
    {
        $this->merge(['request_id' => $this->header('Idempotency-Key')]);
    }

    public function rules(): array
    {
        return [
            'window_id' => 'required|integer|exists:arrival_windows,id',
            'request_id' => 'bail|required|string|uuid',
            'user_id' => 'missing',
            'price_yer' => 'missing',
            'payment_mode' => 'missing',
        ];
    }
}

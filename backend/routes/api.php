<?php

use App\Http\Controllers\AppointmentController;
use App\Http\Controllers\AuthController;
use App\Http\Controllers\OfferingController;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->group(function () {
    Route::get('offerings', [OfferingController::class, 'index']);
    Route::get('offerings/{offering}/availability', [OfferingController::class, 'availability']);
    Route::post('auth/otp/request', [AuthController::class, 'requestCode'])->middleware('throttle:10,1');
    Route::post('auth/otp/verify', [AuthController::class, 'verify'])->middleware('throttle:15,1');

    Route::middleware('auth:sanctum')->group(function () {
        Route::get('me', [AuthController::class, 'me']);
        Route::patch('me', [AuthController::class, 'update']);
        Route::post('auth/logout', [AuthController::class, 'logout']);
        Route::get('appointments', [AppointmentController::class, 'index']);
        Route::post('appointments', [AppointmentController::class, 'store']);
        Route::get('appointments/{id}', [AppointmentController::class, 'show'])->whereNumber('id');
        Route::post('appointments/{id}/cancel', [AppointmentController::class, 'cancel'])->whereNumber('id');
    });
});

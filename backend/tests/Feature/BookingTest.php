<?php

use App\Models\Appointment;
use App\Models\ArrivalWindow;
use App\Models\User;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;
use Laravel\Sanctum\Sanctum;

beforeEach(function () {
    $this->seed();
    $this->patient = User::wherePhone('770000001')->firstOrFail();
    $this->other = User::wherePhone('770000002')->firstOrFail();
    $this->window = ArrivalWindow::firstOrFail();
    $this->payload = ['window_id' => $this->window->id];
    $this->headers = ['Idempotency-Key' => (string) Str::uuid()];
    $this->url = '/api/v1/appointments';
    $this->availability = '/api/v1/offerings/'.$this->window->offering_id.'/availability';
});

it('F01 searches by doctor and excludes unpublished days', function () {
    $this->getJson('/api/v1/offerings?q='.urlencode('سامي'))->assertOk()
        ->assertJsonCount(1, 'data')->assertJsonPath('data.0.service', 'متابعة الأطفال');
    $this->getJson($this->availability)->assertJsonPath('data.0.remaining', 1);
    $this->window->changeCapacity(1, false);
    $this->getJson($this->availability)->assertJsonCount(6, 'data')
        ->assertJsonMissing(['id' => $this->window->id]);
});

it('F02 requires login', function () {
    $this->postJson($this->url, $this->payload, $this->headers)->assertUnauthorized();
    $this->assertDatabaseCount('appointments', 0);
});

it('F03 validates the window and request key', function () {
    Sanctum::actingAs($this->patient);
    $this->postJson($this->url, ['window_id' => -1])->assertUnprocessable()
        ->assertJsonValidationErrors(['window_id', 'request_id']);
});

it('F04 books the selected date and snapshots the facility price', function () {
    Sanctum::actingAs($this->patient);
    $this->postJson($this->url, $this->payload, $this->headers)->assertCreated()
        ->assertJsonPath('data.price_yer', 5000)->assertJsonPath('data.payment_mode', 'PAY_AT_FACILITY')
        ->assertJsonPath('data.date', $this->window->date)->assertJsonPath('data.status', 'confirmed');
    $this->window->offering->update(['price_yer' => 9100]);
    $this->getJson($this->url.'/1')->assertJsonPath('data.price_yer', 5000);
    $this->assertDatabaseHas('appointments', ['user_id' => $this->patient->id, 'cancelled_at' => null]);
});

it('F05 protects the last seat', function () {
    Sanctum::actingAs($this->patient);
    $this->postJson($this->url, $this->payload, $this->headers)->assertCreated();
    Sanctum::actingAs($this->other);
    $this->postJson($this->url, $this->payload, $this->headers)->assertConflict();
    $this->assertDatabaseCount('appointments', 1);
});

it('F06 safely retries a request and rejects a changed payload', function () {
    Sanctum::actingAs($this->patient);
    $id = $this->postJson($this->url, $this->payload, $this->headers)->assertCreated()->json('data.id');
    $this->postJson($this->url, $this->payload, $this->headers)->assertOk()->assertJsonPath('data.id', $id);
    $this->postJson($this->url, ['window_id' => 2], $this->headers)->assertConflict();
    $this->assertDatabaseCount('appointments', 1);
});

it('F07 hides other patients appointments', function () {
    Sanctum::actingAs($this->patient);
    $this->postJson($this->url, $this->payload, $this->headers)->assertCreated();
    Sanctum::actingAs($this->other);
    $this->getJson($this->url.'/1')->assertNotFound();
});

it('F08 scopes the list to the current account', function () {
    Sanctum::actingAs($this->patient);
    $this->postJson($this->url, $this->payload, $this->headers)->assertCreated();
    Sanctum::actingAs($this->other);
    $this->postJson($this->url, ['window_id' => 2], $this->headers)->assertCreated();
    $this->getJson($this->url)->assertJsonCount(1, 'data')->assertJsonPath('data.0.id', 2);
});

it('F09 prevents cancellation by another patient', function () {
    Sanctum::actingAs($this->patient);
    $this->postJson($this->url, $this->payload, $this->headers)->assertCreated();
    Sanctum::actingAs($this->other);
    $this->postJson($this->url.'/1/cancel')->assertNotFound();
    expect(Appointment::first()->cancelled_at)->toBeNull();
});

it('F10 cancels and makes the seat available again', function () {
    Sanctum::actingAs($this->patient);
    $this->postJson($this->url, $this->payload, $this->headers)->assertCreated();
    $this->getJson($this->availability)->assertJsonPath('data.0.remaining', 0);
    $this->postJson($this->url.'/1/cancel')->assertOk()->assertJsonPath('data.status', 'cancelled');
    $this->getJson($this->availability)->assertJsonPath('data.0.remaining', 1);
    Sanctum::actingAs($this->other);
    $this->postJson($this->url, $this->payload, $this->headers)->assertCreated();
});

it('F11 rejects a second cancellation', function () {
    Sanctum::actingAs($this->patient);
    $this->postJson($this->url, $this->payload, $this->headers)->assertCreated();
    $this->postJson($this->url.'/1/cancel')->assertOk();
    $this->postJson($this->url.'/1/cancel')->assertConflict();
});

it('F12 rejects forged patient and price', function () {
    Sanctum::actingAs($this->patient);
    $this->postJson($this->url, $this->payload + ['price_yer' => 0, 'user_id' => $this->other->id], $this->headers)
        ->assertUnprocessable()->assertJsonValidationErrors(['user_id', 'price_yer']);
    $this->assertDatabaseCount('appointments', 0);
});

it('F13 refuses late cancellation', function () {
    Sanctum::actingAs($this->patient);
    $this->postJson($this->url, $this->payload, $this->headers)->assertCreated();
    $this->travelTo($this->window->startTime());
    $this->postJson($this->url.'/1/cancel')->assertConflict();
});

it('F14 prevents duplicate bookings and unsafe capacity changes', function () {
    $this->window->changeCapacity(2, true);
    Sanctum::actingAs($this->patient);
    $this->postJson($this->url, $this->payload, $this->headers)->assertCreated();
    $this->postJson($this->url, $this->payload, ['Idempotency-Key' => (string) Str::uuid()])->assertConflict();
    Sanctum::actingAs($this->other);
    $this->postJson($this->url, $this->payload, $this->headers)->assertCreated();
    expect(fn () => $this->window->changeCapacity(1, true))->toThrow(ValidationException::class);
});

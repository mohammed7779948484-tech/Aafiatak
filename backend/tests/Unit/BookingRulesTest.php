<?php

use App\Services\BookingRules;

it('U01 subtracts confirmed bookings', function () {
    expect(BookingRules::remaining(5, 2))->toBe(3);
});

it('U02 reports zero for a full window', function () {
    expect(BookingRules::remaining(2, 2))->toBe(0);
});

it('U03 never displays negative seats', function () {
    expect(BookingRules::remaining(2, 3))->toBe(0);
});

beforeEach(function () {
    $this->start = new DateTimeImmutable('2027-01-01T10:00:00+03:00');
    $this->before = $this->start->modify('-1 second');
});

it('U04 allows booking before arrival', function () {
    expect(BookingRules::canBook(true, $this->start, $this->before))->toBeTrue();
});

it('U05 refuses an unpublished window', function () {
    expect(BookingRules::canBook(false, $this->start, $this->before))->toBeFalse();
});

it('U06 closes at the start time', function () {
    expect(BookingRules::canBook(true, $this->start, $this->start))->toBeFalse();
});

it('U07 only allows early cancellation', function () {
    expect(BookingRules::canCancel(false, $this->start, $this->before))->toBeTrue()
        ->and(BookingRules::canCancel(false, $this->start, $this->start))->toBeFalse();
});

it('U08 rejects repeat cancellation', function () {
    expect(BookingRules::canCancel(true, $this->start, $this->before))->toBeFalse();
});

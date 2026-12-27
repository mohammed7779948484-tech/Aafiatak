<?php

namespace App\Services;

use DateTimeInterface;

class BookingRules
{
    public static function remaining(int $capacity, int $reserved): int
    {
        return max(0, $capacity - $reserved);
    }

    public static function canBook(bool $published, DateTimeInterface $start, DateTimeInterface $now): bool
    {
        return $published && $now < $start;
    }

    public static function canCancel(bool $cancelled, DateTimeInterface $start, DateTimeInterface $now): bool
    {
        return ! $cancelled && $now < $start;
    }
}

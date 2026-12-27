<?php

return [
    'otp' => env('DEMO_OTP', false),
    'otp_seconds' => (int) env('OTP_SECONDS', 180),
    'resend_seconds' => (int) env('OTP_RESEND_SECONDS', 30),
    'otp_digits' => (int) env('OTP_DIGITS', 6),
    'admin_password' => env('DEMO_ADMIN_PASSWORD'),
];

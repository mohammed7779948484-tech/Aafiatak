<?php

// Optional live MariaDB exercise, run from backend with php tests/Manual/last_seat.php.
use App\Models\ArrivalWindow;
use App\Models\User;
use Illuminate\Contracts\Console\Kernel;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Concurrency;
use Illuminate\Support\Str;

require __DIR__.'/../../vendor/autoload.php';
$app = require __DIR__.'/../../bootstrap/app.php';
$app->make(Kernel::class)->bootstrap();

if (! app()->environment('local') || ! config('demo.otp') || config('database.default') !== 'mysql'
    || config('database.connections.mysql.host') !== '127.0.0.1' || config('database.connections.mysql.database') !== 'aafiatak_local') {
    throw new RuntimeException('Only use the isolated local Aafiatak demo.');
}
$window = ArrivalWindow::where('capacity', 1)->where('published', true)
    ->where('date', '>', today('Asia/Aden')->toDateString())->doesntHave('activeAppointments')->firstOrFail();
$windowId = $window->id;
$keys = [(string) Str::uuid(), (string) Str::uuid()];
$start = microtime(true) + 3;
$jobs = [];
foreach (['770000001', '770000002'] as $index => $phone) {
    $key = $keys[$index];
    $jobs[] = function () use ($phone, $windowId, $key, $start) {
        $patient = User::where('phone', $phone)->where('is_admin', false)->firstOrFail();
        $token = $patient->createToken('last-seat-test', ['patient'], now()->addMinute());
        try {
            $request = Request::create('/api/v1/appointments', 'POST', ['window_id' => $windowId]);
            $request->headers->set('Authorization', 'Bearer '.$token->plainTextToken);
            $request->headers->set('Accept', 'application/json');
            $request->headers->set('Idempotency-Key', $key);
            usleep(max(0, (int) (($start - microtime(true)) * 1000000)));
            $began = microtime(true);
            $status = app()->handle($request)->getStatusCode();

            return [$status, $began, microtime(true)];
        } finally {
            $token->accessToken->delete();
        }
    };
}

try {
    [$first, $second] = Concurrency::driver('process')->run($jobs);
    $codes = [$first[0], $second[0]];
    sort($codes);
    $count = $window->activeAppointments()->count();
    $overlap = max($first[1], $second[1]) < min($first[2], $second[2]);
    echo 'HTTP '.implode(', ', $codes).", reserved: $count, overlapping: ".($overlap ? 'yes' : 'no').PHP_EOL;
    if ($codes !== [201, 409] || $count !== 1 || ! $overlap) {
        throw new RuntimeException('Last-seat concurrency test failed or did not overlap.');
    }
} finally {
    // Release only the test reservations created by this run.
    $window->activeAppointments()->whereIn('request_id', $keys)->update(['cancelled_at' => now()]);
}

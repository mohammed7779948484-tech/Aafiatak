<?php

use App\Filament\Resources\ArrivalWindows\Pages\ManageArrivalWindows;
use App\Models\ArrivalWindow;
use App\Models\User;
use Filament\Auth\Pages\Login;
use Illuminate\Support\Facades\Storage;
use Livewire\Livewire;

beforeEach(function () {
    Storage::fake('local');
    $this->seed();
    $this->phone = ['phone' => '770000001'];
    $this->requestUrl = '/api/v1/auth/otp/request';
    $this->verifyUrl = '/api/v1/auth/otp/verify';
});

it('F15 issues a real token once, updates the patient, then revokes it', function () {
    $this->postJson($this->requestUrl, $this->phone)->assertOk()->assertJsonMissingPath('code');
    $code = Storage::disk('local')->get('otp-770000001.txt');
    $otp = $this->phone + ['code' => $code];
    $token = $this->postJson($this->verifyUrl, $otp)->assertOk()->json('token');
    $this->postJson($this->verifyUrl, $otp)->assertUnprocessable();
    $this->withToken($token)->getJson('/api/v1/me')->assertOk()->assertJsonPath('data.phone', '770000001');
    $this->patchJson('/api/v1/me', ['name' => 'اسم جديد', 'is_admin' => true])->assertOk();
    $this->assertDatabaseHas('users', ['phone' => '770000001', 'name' => 'اسم جديد', 'is_admin' => false]);
    $this->postJson('/api/v1/auth/logout')->assertNoContent();
    $this->app['auth']->forgetGuards();
    $this->getJson('/api/v1/me')->assertUnauthorized();
});

it('F16 handles invalid input, wrong OTP, resend and expiration', function () {
    $this->postJson($this->requestUrl, ['phone' => '123'])->assertUnprocessable();
    $this->postJson($this->requestUrl, $this->phone)->assertOk();
    $code = Storage::disk('local')->get('otp-770000001.txt');
    $this->postJson($this->requestUrl, $this->phone)->assertTooManyRequests();
    $this->postJson($this->verifyUrl, $this->phone + ['code' => '000000'])->assertUnprocessable();
    $this->travel(config('demo.otp_seconds') + 1)->seconds();
    $this->postJson($this->verifyUrl, $this->phone + ['code' => $code])->assertUnprocessable();
    $this->assertDatabaseCount('personal_access_tokens', 0);
});

it('F17 requires an administrator for Filament', function () {
    $this->get('/admin')->assertRedirect('/admin/login');
    $this->actingAs(User::wherePhone('770000001')->first())->get('/admin')->assertForbidden();
});

it('F18 renders both management pages for the administrator', function () {
    $this->actingAs(User::where('is_admin', true)->firstOrFail());
    $this->get('/admin')->assertOk();
    $this->get('/admin/appointments')->assertOk()->assertSee('المواعيد');
    $this->get('/admin/arrival-windows')->assertOk()->assertSee('التحرير');
});

it('F19 blocks the development channel when disabled', function () {
    config(['demo.otp' => false]);
    $this->postJson($this->requestUrl, $this->phone)->assertStatus(503);
});

it('F20 logs the admin into Filament and changes the capacity visible to patients', function () {
    Livewire::test(Login::class)
        ->set('data.email', 'admin@aafiatak.test')
        ->set('data.password', config('demo.admin_password'))
        ->call('authenticate')
        ->assertHasNoErrors();
    $this->assertAuthenticated();
    $window = ArrivalWindow::firstOrFail();
    Livewire::test(ManageArrivalWindows::class)
        ->callTableAction('changeCapacity', $window, ['capacity' => 7, 'published' => true])
        ->assertHasNoTableActionErrors();
    $this->getJson('/api/v1/offerings/'.$window->offering_id.'/availability')
        ->assertJsonPath('data.0.remaining', 7);
});

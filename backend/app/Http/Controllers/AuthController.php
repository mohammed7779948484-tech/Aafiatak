<?php

namespace App\Http\Controllers;

use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\ValidationException;

class AuthController extends Controller
{
    private function patient(Request $request): User
    {
        abort_unless(app()->environment('local', 'testing') && config('demo.otp'), 503, 'قناة الدخول التجريبية غير متاحة');
        $request->validate(['phone' => ['required', 'string', 'regex:/^7[0-9]{8}$/']], [
            'phone.regex' => 'أدخل رقمًا من تسعة أرقام يبدأ بـ 7',
        ]);
        $user = User::where('phone', $request->phone)->where('is_admin', false)->first();
        if (! $user) {
            throw ValidationException::withMessages(['phone' => 'استخدم أحد حسابات العرض التجريبية']);
        }

        return $user;
    }

    public function requestCode(Request $request)
    {
        $user = $this->patient($request);
        $key = 'otp:'.$user->id;
        $delay = config('demo.resend_seconds');
        $ttl = config('demo.otp_seconds');
        $digits = config('demo.otp_digits');
        abort_unless(Cache::add($key.':sent', true, $delay), 429, 'انتظر قبل طلب رمز جديد');
        $code = (string) random_int(10 ** ($digits - 1), 10 ** $digits - 1);

        Cache::put($key, ['hash' => Hash::make($code), 'attempts' => 0, 'until' => now()->addSeconds($ttl)], $ttl);
        // بديل واتساب في بيئة العرض فقط. لا ترسل الرمز إلى عميل API.
        Storage::disk('local')->put('otp-'.$user->phone.'.txt', $code);

        return response()->json(['expires_in' => $ttl, 'resend_in' => $delay, 'digits' => $digits]);
    }

    public function verify(Request $request)
    {
        $user = $this->patient($request);
        $request->validate(['code' => ['required', 'string', 'digits:'.config('demo.otp_digits')]]);
        $key = 'otp:'.$user->id;

        return Cache::lock($key.':lock', 10)->block(3, function () use ($request, $user, $key) {
            $otp = Cache::get($key);
            if (! $otp || ! Hash::check($request->code, $otp['hash'])) {
                if ($otp && ++$otp['attempts'] < 5) {
                    Cache::put($key, $otp, $otp['until']);
                } else {
                    Cache::forget($key);
                    Storage::disk('local')->delete('otp-'.$user->phone.'.txt');
                }
                throw ValidationException::withMessages(['code' => 'الرمز خاطئ أو منتهي الصلاحية']);
            }
            Cache::forget($key);
            Cache::forget($key.':sent');
            Storage::disk('local')->delete('otp-'.$user->phone.'.txt');

            return response()->json([
                'token' => $user->createToken('patient', ['patient'], now()->addHours(8))->plainTextToken,
                'data' => $user->only('id', 'name', 'phone'),
            ]);
        });
    }

    public function me(Request $request)
    {
        return ['data' => $request->user()->only('id', 'name', 'phone')];
    }

    public function update(Request $request)
    {
        $request->user()->update($request->validate(['name' => 'required|string|min:2|max:60']));

        return $this->me($request);
    }

    public function logout(Request $request)
    {
        $request->user()->currentAccessToken()->delete();

        return response()->noContent();
    }
}

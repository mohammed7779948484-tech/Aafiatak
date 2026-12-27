<?php

namespace App\Http\Controllers;

use App\Http\Requests\BookAppointmentRequest;
use App\Http\Resources\AppointmentResource;
use App\Models\ArrivalWindow;
use App\Services\BookingRules;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class AppointmentController extends Controller
{
    public function index(Request $request)
    {
        $mine = $request->user()->appointments()->with('window.offering.doctor')->latest('id');

        return AppointmentResource::collection($mine->get());
    }

    public function show(Request $request, int $id)
    {
        return new AppointmentResource($request->user()->appointments()->findOrFail($id));
    }

    public function store(BookAppointmentRequest $request)
    {
        $user = $request->user();
        $key = $request->validated('request_id');
        try {
            return DB::transaction(function () use ($request, $user, $key) {
                // كل حجز وإلغاء يقفل نافذة الوصول نفسها قبل تغيير السعة.
                $window = ArrivalWindow::lockForUpdate()->findOrFail($request->integer('window_id'));
                $previous = $user->appointments()->where('request_id', $key)->first();
                if ($previous) {
                    abort_if($previous->arrival_window_id !== $window->id, 409, 'مفتاح مستخدم لموعد آخر');

                    return new AppointmentResource($previous);
                }

                abort_unless($window->open(), 409, 'أُغلق الحجز لهذا اليوم');
                abort_if($window->activeAppointments()->where('user_id', $user->id)->exists(), 409, 'لديك موعد لهذا اليوم بالفعل');
                $remaining = BookingRules::remaining($window->capacity, $window->activeAppointments()->count());
                abort_if($remaining === 0, 409, 'نفدت السعة لهذا اليوم');

                $appointment = $user->appointments()->create([
                    'arrival_window_id' => $window->id,
                    'price_yer' => $window->offering->price_yer,
                    'request_id' => $key,
                ]);

                return (new AppointmentResource($appointment->refresh()))->response()->setStatusCode(201);
            }, 3);
        } catch (UniqueConstraintViolationException) {
            abort(409, 'مفتاح مستخدم لموعد آخر');
        }
    }

    public function cancel(Request $request, int $id)
    {
        $mine = $request->user()->appointments()->findOrFail($id);

        return DB::transaction(function () use ($mine) {
            $window = ArrivalWindow::lockForUpdate()->findOrFail($mine->arrival_window_id);
            $mine->refresh()->setRelation('window', $window);
            abort_unless($mine->canCancel(), 409, 'لم يعد هذا الموعد قابلًا للإلغاء');
            $mine->cancelled_at = now();
            $mine->save();

            return new AppointmentResource($mine);
        }, 3);
    }
}

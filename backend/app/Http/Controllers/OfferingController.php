<?php

namespace App\Http\Controllers;

use App\Http\Resources\OfferingResource;
use App\Models\Offering;
use App\Services\BookingRules;
use Illuminate\Http\Request;

class OfferingController extends Controller
{
    public function index(Request $request)
    {
        $request->validate(['q' => 'nullable|string|max:80']);
        $query = Offering::with('doctor');
        if ($request->filled('q')) {
            $search = '%'.$request->q.'%';
            $query->where('service', 'like', $search)
                ->orWhere('branch', 'like', $search)
                ->orWhereHas('doctor', fn ($doctor) => $doctor->where('name', 'like', $search)
                    ->orWhere('specialty', 'like', $search));
        }

        return OfferingResource::collection($query->orderBy('id')->get());
    }

    public function availability(Offering $offering)
    {
        $windows = $offering->windows()->where('published', true)
            ->where('date', '>=', today('Asia/Aden')->toDateString())
            ->withCount('activeAppointments')->orderBy('date')->get();

        return ['data' => $windows->filter(fn ($window) => $window->open())
            ->map(fn ($window) => [
                'id' => $window->id,
                'date' => $window->date,
                'start' => substr($window->starts_at, 0, 5),
                'end' => substr($window->ends_at, 0, 5),
                'remaining' => BookingRules::remaining($window->capacity, $window->active_appointments_count),
            ])->values()];
    }
}

<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Itinerary;
use App\Models\ItinerarySpot;
use Illuminate\Http\Request;

class ItineraryController extends Controller
{
    public function index(Request $request)
    {
        $itineraries = Itinerary::with('spots.touristSpot')
            ->where('user_id', $request->user()->id)
            ->latest()
            ->get();

        return response()->json([
            'success' => true,
            'data' => $itineraries,
        ]);
    }

    public function store(Request $request)
    {
        $validated = $request->validate([
            'title' => ['required', 'string', 'max:255'],
            'description' => ['nullable', 'string'],
            'travel_date' => ['nullable', 'date'],
            'spots' => ['nullable', 'array'],
            'spots.*.tourist_spot_id' => ['required_with:spots', 'exists:tourist_spots,id'],
            'spots.*.sequence' => ['nullable', 'integer'],
        ]);

        $itinerary = Itinerary::create([
            'user_id' => $request->user()->id,
            'title' => $validated['title'],
            'description' => $validated['description'] ?? null,
            'travel_date' => $validated['travel_date'] ?? null,
        ]);

        if (! empty($validated['spots'])) {
            foreach ($validated['spots'] as $spot) {
                ItinerarySpot::create([
                    'itinerary_id' => $itinerary->id,
                    'tourist_spot_id' => $spot['tourist_spot_id'],
                    'sequence' => $spot['sequence'] ?? 0,
                ]);
            }
        }

        return response()->json([
            'success' => true,
            'message' => 'Itinerary created successfully.',
            'data' => $itinerary->load('spots.touristSpot'),
        ], 201);
    }

    public function show(Request $request, $id)
    {
        $itinerary = Itinerary::with('spots.touristSpot')
            ->where('user_id', $request->user()->id)
            ->findOrFail($id);

        return response()->json([
            'success' => true,
            'data' => $itinerary,
        ]);
    }
}
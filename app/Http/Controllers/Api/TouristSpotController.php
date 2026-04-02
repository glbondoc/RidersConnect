<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\TouristSpot;

class TouristSpotController extends Controller
{
    public function index()
    {
        $spots = TouristSpot::latest()->get();

        return response()->json([
            'success' => true,
            'data' => $spots,
        ]);
    }
}
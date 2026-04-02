<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class ItinerarySpot extends Model
{
    use HasFactory;

    protected $fillable = [
        'itinerary_id',
        'tourist_spot_id',
        'sequence',
    ];

    public function itinerary()
    {
        return $this->belongsTo(Itinerary::class);
    }

    public function touristSpot()
    {
        return $this->belongsTo(TouristSpot::class);
    }
}

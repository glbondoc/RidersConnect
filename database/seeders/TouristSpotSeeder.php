<?php

namespace Database\Seeders;

use App\Models\TouristSpot;
use Illuminate\Database\Seeder;

class TouristSpotSeeder extends Seeder
{
    public function run(): void
    {
        TouristSpot::insert([
            [
                'name' => 'Mountain View Deck',
                'description' => 'Beautiful scenic stop for riders.',
                'latitude' => 14.5995000,
                'longitude' => 120.9842000,
                'image_url' => null,
                'created_at' => now(),
                'updated_at' => now(),
            ],
            [
                'name' => 'Lakeside Park',
                'description' => 'Popular destination for group rides.',
                'latitude' => 14.7000000,
                'longitude' => 121.0000000,
                'image_url' => null,
                'created_at' => now(),
                'updated_at' => now(),
            ],
            [
                'name' => 'Hilltop Stopover',
                'description' => 'A nice checkpoint for club rides.',
                'latitude' => 14.6500000,
                'longitude' => 121.0500000,
                'image_url' => null,
                'created_at' => now(),
                'updated_at' => now(),
            ],
        ]);
    }
}

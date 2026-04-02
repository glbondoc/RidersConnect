<?php

namespace Tests\Feature;

use App\Models\Club;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ClubTest extends TestCase
{
    use RefreshDatabase;

    public function test_authenticated_user_can_create_club(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        $response = $this->postJson('/api/clubs', [
            'name' => 'Weekend Riders',
            'description' => 'Club for weekend rides',
        ]);

        $response->assertStatus(201)
            ->assertJsonFragment([
                'name' => 'Weekend Riders',
            ]);
    }

    public function test_authenticated_user_can_join_club(): void
    {
        $owner = User::factory()->create();
        $member = User::factory()->create();

        $club = Club::create([
            'name' => 'Road Explorers',
            'description' => 'Ride together',
            'owner_id' => $owner->id,
        ]);

        Sanctum::actingAs($member);

        $response = $this->postJson("/api/clubs/{$club->id}/join");

        $response->assertOk()
            ->assertJsonFragment([
                'message' => 'Joined club successfully.',
            ]);
    }
}

<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Club;
use App\Models\ClubMember;
use Illuminate\Http\Request;

class ClubController extends Controller
{
    public function index()
    {
        $clubs = Club::with('owner')->latest()->get();

        return response()->json([
            'success' => true,
            'data' => $clubs,
        ]);
    }

    public function store(Request $request)
    {
        $validated = $request->validate([
            'name' => ['required', 'string', 'max:255'],
            'description' => ['nullable', 'string'],
        ]);

        $club = Club::create([
            'name' => $validated['name'],
            'description' => $validated['description'] ?? null,
            'owner_id' => $request->user()->id,
        ]);

        ClubMember::create([
            'club_id' => $club->id,
            'user_id' => $request->user()->id,
            'role' => 'owner',
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Club created successfully.',
            'data' => $club,
        ], 201);
    }

    public function show($id)
    {
        $club = Club::with(['owner', 'members.user'])->findOrFail($id);

        return response()->json([
            'success' => true,
            'data' => $club,
        ]);
    }

    public function join(Request $request, $id)
    {
        $club = Club::findOrFail($id);

        $exists = ClubMember::where('club_id', $club->id)
            ->where('user_id', $request->user()->id)
            ->exists();

        if ($exists) {
            return response()->json([
                'success' => false,
                'message' => 'User is already a member of this club.',
            ], 422);
        }

        $membership = ClubMember::create([
            'club_id' => $club->id,
            'user_id' => $request->user()->id,
            'role' => 'member',
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Joined club successfully.',
            'data' => $membership,
        ]);
    }

    public function members($id)
    {
        $club = Club::findOrFail($id);

        $members = ClubMember::with('user')
            ->where('club_id', $club->id)
            ->get();

        return response()->json([
            'success' => true,
            'data' => $members,
        ]);
    }
}
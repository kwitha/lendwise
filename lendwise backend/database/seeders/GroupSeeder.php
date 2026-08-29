<?php

namespace Database\Seeders;

use App\Models\Group;
use App\Models\LoanOfficer;
use App\Models\User;
use Illuminate\Database\Seeder;

class GroupSeeder extends Seeder
{
    public function run(): void
    {
        $officer1 = LoanOfficer::whereHas('user', fn($q) =>
            $q->where('email', 'james.mwangi@lendwise.com')
        )->first();

        $officer2 = LoanOfficer::whereHas('user', fn($q) =>
            $q->where('email', 'grace.wanjiku@lendwise.com')
        )->first();

        // ── Group 1 — Mathare Traders ────────────────────────────
        Group::create([
            'loan_officer_id'       => $officer1->id,
            'name'                  => 'Mathare Traders',
            'meeting_day'           => 'monday',
            'meeting_time'          => '09:00',
            'meeting_venue'         => 'Mathare Community Hall',
            'circle_level'          => 1,
            'status'                => 'active',
            'formed_at'             => now()->subMonths(3)->toDateString(),
            'training_completed_at' => now()->subMonths(3)->toDateString(),
            'has_arrears'           => false,
        ]);

        // ── Group 2 — Kibera Business Group ─────────────────────
        Group::create([
            'loan_officer_id'       => $officer2->id,
            'name'                  => 'Kibera Business Group',
            'meeting_day'           => 'wednesday',
            'meeting_time'          => '10:00',
            'meeting_venue'         => 'Kibera Resource Centre',
            'circle_level'          => 1,
            'status'                => 'active',
            'formed_at'             => now()->subMonths(2)->toDateString(),
            'training_completed_at' => now()->subMonths(2)->toDateString(),
            'has_arrears'           => false,
        ]);

        // ── Group 3 — Still in Training ─────────────────────────
        Group::create([
            'loan_officer_id' => $officer1->id,
            'name'            => 'Westlands Entrepreneurs',
            'meeting_day'     => 'friday',
            'meeting_time'    => '11:00',
            'meeting_venue'   => 'Westlands Community Centre',
            'circle_level'    => 1,
            'status'          => 'training',
            'formed_at'       => now()->subWeeks(1)->toDateString(),
            'has_arrears'     => false,
        ]);
    }
}
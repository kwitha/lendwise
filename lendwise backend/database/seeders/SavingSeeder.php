<?php

namespace Database\Seeders;

use App\Models\Group;
use App\Models\Meeting;
use App\Models\Saving;
use Illuminate\Database\Seeder;

class SavingSeeder extends Seeder
{
    public function run(): void
    {
        $activeGroups = Group::where('status', 'active')
            ->with(['members' => fn($q) => $q->where('status', 'active')])
            ->get();

        foreach ($activeGroups as $group) {
            $completedMeetings = $group->meetings()
                ->where('status', 'completed')
                ->orderBy('meeting_date')
                ->get();

            foreach ($completedMeetings as $meeting) {
                $totalSavings = 0;

                foreach ($group->members as $member) {
                    // Vary savings amount — min 100, some save more
                    $amount = collect([100, 200, 300, 500])->random();

                    $saving = Saving::create([
                        'meeting_id'      => $meeting->id,
                        'group_member_id' => $member->id,
                        'amount'          => $amount,
                        'is_present'      => true,
                        'running_balance' => $member->total_savings,
                        'recorded_by'     => $group->loanOfficer->user->id,
                    ]);

                    $totalSavings += $amount;
                }

                // Update meeting total savings collected
                $meeting->update([
                    'total_savings_collected' => $totalSavings,
                ]);
            }
        }
    }
}
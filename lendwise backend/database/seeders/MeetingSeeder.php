<?php

namespace Database\Seeders;

use App\Models\Group;
use App\Models\Meeting;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Database\Seeder;

class MeetingSeeder extends Seeder
{
    public function run(): void
    {
        $activeGroups = Group::where('status', 'active')
            ->with('loanOfficer.user')
            ->get();

        foreach ($activeGroups as $group) {
            $officer       = $group->loanOfficer->user;
            $meetingDay    = $group->meeting_day->value;
            $meetingNumber = 0;

            // Generate 8 past completed meetings
            $startDate = Carbon::parse($group->training_completed_at)
                ->next($meetingDay);

            for ($i = 0; $i < 8; $i++) {
                $meetingNumber++;
                $meetingDate = $startDate->copy()->addWeeks($i);

                // Only create meetings in the past
                if ($meetingDate->isFuture()) break;

                Meeting::create([
                    'group_id'                   => $group->id,
                    'meeting_date'               => $meetingDate->toDateString(),
                    'meeting_number'             => $meetingNumber,
                    'status'                     => 'completed',
                    'disbursement_allowed'       => true,
                    'total_savings_collected'    => 0.00, // updated by SavingSeeder
                    'total_repayments_collected' => 0.00, // updated by LoanSeeder
                    'total_expenses'             => 200.00,
                    'minutes'                    => "Meeting #{$meetingNumber} conducted successfully. "
                        . "All members present. Savings collected. "
                        . "Loans reviewed and approved where applicable.",
                    'recorded_by'               => $officer->id,
                    'started_at'                => $meetingDate->setTime(9, 0),
                    'closed_at'                 => $meetingDate->setTime(11, 0),
                ]);
            }

            // One upcoming scheduled meeting
            $nextMeetingDate = $startDate->copy()->addWeeks($meetingNumber);
            if ($nextMeetingDate->isFuture()) {
                $meetingNumber++;
                Meeting::create([
                    'group_id'             => $group->id,
                    'meeting_date'         => $nextMeetingDate->toDateString(),
                    'meeting_number'       => $meetingNumber,
                    'status'              => 'scheduled',
                    'disbursement_allowed' => false,
                    'recorded_by'         => $officer->id,
                ]);
            }
        }
    }
}
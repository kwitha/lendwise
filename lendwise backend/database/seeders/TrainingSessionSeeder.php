<?php

namespace Database\Seeders;

use App\Models\Group;
use App\Models\TrainingSession;
use App\Models\User;
use Illuminate\Database\Seeder;

class TrainingSessionSeeder extends Seeder
{
    public function run(): void
    {
        // Training sessions for active groups only
        $groups = Group::whereIn('status', ['active'])->get();

        foreach ($groups as $group) {
            $officer = $group->loanOfficer->user;

            for ($day = 1; $day <= 3; $day++) {
                TrainingSession::create([
                    'group_id'          => $group->id,
                    'day_number'        => $day,
                    'conducted_by'      => $officer->id,
                    'session_date'      => $group->formed_at->addDays($day - 1)->toDateString(),
                    'topics_covered'    => $this->topicsForDay($day),
                    'notes'             => "Day {$day} training completed successfully.",
                    'leaders_elected'   => $day === 3,
                    'meeting_day_set'   => $day === 3,
                    'rules_explained'   => $day === 3,
                    'products_explained'=> $day === 3,
                ]);
            }
        }

        // Day 1 only for training group
        $trainingGroup = Group::where('status', 'training')->first();
        if ($trainingGroup) {
            TrainingSession::create([
                'group_id'          => $trainingGroup->id,
                'day_number'        => 1,
                'conducted_by'      => $trainingGroup->loanOfficer->user->id,
                'session_date'      => $trainingGroup->formed_at->toDateString(),
                'topics_covered'    => $this->topicsForDay(1),
                'notes'             => 'Day 1 training completed. Members introduced to LendWise.',
                'leaders_elected'   => false,
                'meeting_day_set'   => false,
                'rules_explained'   => false,
                'products_explained'=> false,
            ]);
        }
    }

    private function topicsForDay(int $day): string
    {
        return match ($day) {
            1 => 'Introduction to LendWise, group lending model, member responsibilities, '
                . 'importance of savings, M-Pesa registration.',
            2 => 'Loan products overview — ChaChap Circle 1 and Circle 2, '
                . 'interest rates, repayment schedules, arrears policy, '
                . 'guarantor responsibilities.',
            3 => 'Election of group leaders (Chairperson, Treasurer, Secretary), '
                . 'setting weekly meeting day, rules and regulations, '
                . 'collateral assessment, business permit requirements.',
            default => '',
        };
    }
}
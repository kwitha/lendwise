<?php

namespace Database\Seeders;

use App\Models\Expense;
use App\Models\ExpenseShare;
use App\Models\Group;
use Illuminate\Database\Seeder;

class ExpenseSeeder extends Seeder
{
    public function run(): void
    {
        $activeGroups = Group::where('status', 'active')
            ->with(['members' => fn($q) => $q->where('status', 'active')])
            ->get();

        foreach ($activeGroups as $group) {
            $completedMeetings = $group->meetings()
                ->where('status', 'completed')
                ->get();

            $treasurer = $group->members
                ->firstWhere('group_role', 'treasurer');

            if (!$treasurer) continue;

            foreach ($completedMeetings as $meeting) {
                $expenses = [
                    ['description' => 'Tea and refreshments', 'amount' => 150.00],
                    ['description' => 'Venue hire',           'amount' => 200.00],
                ];

                foreach ($expenses as $expenseData) {
                    $memberCount    = $group->members->count();
                    $perMemberShare = round($expenseData['amount'] / $memberCount, 2);
                    $roundingDiff   = $expenseData['amount'] - ($perMemberShare * $memberCount);

                    $expense = Expense::create([
                        'meeting_id'      => $meeting->id,
                        'description'     => $expenseData['description'],
                        'total_amount'    => $expenseData['amount'],
                        'split_among'     => $memberCount,
                        'per_member_share'=> $perMemberShare,
                        'recorded_by'     => $treasurer->user_id,
                    ]);

                    // Create shares for each member — all marked as paid
                    foreach ($group->members->values() as $index => $member) {
                        $share = ($index === $memberCount - 1)
                            ? $perMemberShare + $roundingDiff
                            : $perMemberShare;

                        ExpenseShare::create([
                            'expense_id'       => $expense->id,
                            'group_member_id'  => $member->id,
                            'amount'           => $share,
                            'is_paid'          => true,
                            'amount_paid'      => $share,
                            'paid_at'          => $meeting->meeting_date,
                            'paid_recorded_by' => $treasurer->user_id,
                        ]);
                    }
                }
            }
        }
    }
}
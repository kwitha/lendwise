<?php

namespace Database\Seeders;

use App\Models\Group;
use App\Models\Loan;
use App\Enums\LoanApproverRole;
use App\Models\LoanApproval;
use App\Models\LoanPaymentAdvice;
use App\Models\LoanRepayment;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Database\Seeder;
use App\Enums\PaymentAdviceStatus;

class LoanSeeder extends Seeder
{
    public function run(): void
    {
        $group1 = Group::where('name', 'Mathare Traders')
            ->with(['members' => fn($q) => $q->where('status', 'active')->with('user')])
            ->first();

        $admin        = User::where('role', 'admin')->first();
        $loanOfficer  = $group1->loanOfficer->user;

        // Get the first completed meeting for loan application
        $firstMeeting = $group1->meetings()
            ->where('status', 'completed')
            ->orderBy('meeting_date')
            ->first();

        if (!$firstMeeting || !$group1->members->count()) return;

        // Give 2 members an active Circle 1 loan
        $borrowers = $group1->members->take(2);

        foreach ($borrowers as $index => $member) {
            $amount        = $index === 0 ? 3000 : 5000;
            $interestRate  = 20.00;
            $totalRepayable= $amount + ($amount * $interestRate / 100);
            $installment   = $totalRepayable / 4;

            $startDate = Carbon::parse($firstMeeting->meeting_date)->addWeek();
            $endDate   = $startDate->copy()->addWeeks(3);

            $loan = Loan::create([
                'application_number'           => 'LW-2024-' . str_pad($index + 1, 5, '0', STR_PAD_LEFT),
                'group_member_id'              => $member->id,
                'applied_at_meeting_id'        => $firstMeeting->id,
                'circle'                       => 1,
                'amount'                       => $amount,
                'duration_weeks'               => 4,
                'interest_rate'                => $interestRate,
                'total_repayable'              => $totalRepayable,
                'weekly_installment'           => $installment,
                'total_paid'                   => $installment * 2, // 2 weeks paid
                'outstanding_balance'          => $totalRepayable - ($installment * 2),
                'is_circle2_first_application' => false,
                'start_date'                   => $startDate->toDateString(),
                'end_date'                     => $endDate->toDateString(),
                'status'                       => 'active',
                'mpesa_reference'              => 'QAB' . strtoupper(substr(md5($member->id), 0, 8)),
                'mpesa_sent_at'                => $firstMeeting->closed_at,
            ]);

            // Create all approvals as approved
            $allApprovers = $group1->members->pluck('user_id')->toArray();
            $allApprovers[] = $loanOfficer->id;
            $allApprovers[] = $admin->id;

            foreach ($allApprovers as $approverId) {
                $approverMember = $group1->members->firstWhere('user_id', $approverId);
                LoanApproval::create([
                    'loan_id'       => $loan->id,
                    'approver_id'   => $approverId,
                    'approver_role' => $approverMember
    ? LoanApproverRole::from($approverMember->group_role->value)
    : ($approverId === $loanOfficer->id
        ? LoanApproverRole::LOAN_OFFICER
        : LoanApproverRole::ADMIN),
                    'status'        => 'approved',
                    'acted_at'      => $firstMeeting->closed_at,
                ]);
            }

            // Generate payment advice — 4 weeks
            $meetingDay = $group1->meeting_day->value;
            $adviceDate = $startDate->copy();

            for ($week = 1; $week <= 4; $week++) {
                $amountDue = $week === 4
                    ? $totalRepayable - ($installment * 3)
                    : $installment;

                $isPaid = $week <= 2; // first 2 weeks paid

                LoanPaymentAdvice::create([
                    'loan_id'            => $loan->id,
                    'week_number'        => $week,
                    'due_date'           => $adviceDate->toDateString(),
                    'amount_due'         => round($amountDue, 2),
                    'amount_paid'        => $isPaid ? round($amountDue, 2) : 0.00,
                    'shortfall'          => 0.00,
                    'status'             => $isPaid
                                          ? PaymentAdviceStatus::COMPLETED
                                          : PaymentAdviceStatus::PENDING,
                    'paid_at_meeting_id' => $isPaid ? $firstMeeting->id : null,
                    
                ]);

                // Create repayment records for paid weeks
                if ($isPaid) {
                    LoanRepayment::create([
                        'loan_id'                => $loan->id,
                        'meeting_id'             => $firstMeeting->id,
                        'loan_payment_advice_id' => LoanPaymentAdvice::where('loan_id', $loan->id)
                            ->where('week_number', $week)->first()->id,
                        'amount_paid'            => round($amountDue, 2),
                        'week_number'            => $week,
                        'payment_type'           => 'self',
                        'recorded_by'            => $loanOfficer->id,
                    ]);
                }

                $adviceDate->addWeek();
            }
        }
    }
}
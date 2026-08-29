<?php

namespace App\Console\Commands;

use App\Models\Loan;
use App\Models\Notification;
use Illuminate\Console\Command;

class CheckExpiredLoans extends Command
{
    protected $signature   = 'lendwise:check-expired-loans';
    protected $description = 'Expire approved loans that missed the 24-hour disbursement window';

    public function handle(): void
    {
        $this->info('Checking for expired loans...');

        // Find approved loans where the meeting closed more than 24hrs ago
        $expiredLoans = Loan::where('status', 'approved')
            ->whereHas('appliedAtMeeting', fn($q) =>
                $q->where('closed_at', '<', now()->subHours(24))
                  ->whereNotNull('closed_at')
            )
            ->with([
                'groupMember.user',
                'groupMember.group.loanOfficer.user',
                'appliedAtMeeting',
            ])
            ->get();

        if ($expiredLoans->isEmpty()) {
            $this->info('No expired loans found.');
            return;
        }

        foreach ($expiredLoans as $loan) {
            $member      = $loan->groupMember;
            $group       = $member->group;
            $loanOfficer = $group->loanOfficer;

            // Mark as expired
            $loan->update(['status' => 'expired']);

            // Notify member
            $memberNotification = Notification::create([
                'user_id'         => $member->user_id,
                'type'            => 'loan_rejected',
                'channel'         => 'both',
                'recipient_phone' => $member->user->mpesa_number,
                'recipient_email' => $member->user->email,
                'message'         => "Dear {$member->user->name}, your loan application "
                    . "{$loan->application_number} of KES " . number_format($loan->amount)
                    . " has expired. The 24-hour disbursement window has passed. "
                    . "Please reapply at your next group meeting.",
                'notifiable_type' => Loan::class,
                'notifiable_id'   => $loan->id,
                'status'          => 'pending',
            ]);

            // Notify loan officer
            $officerNotification = Notification::create([
                'user_id'         => $loanOfficer->user_id,
                'type'            => 'general',
                'channel'         => 'both',
                'recipient_phone' => $loanOfficer->user->phone,
                'recipient_email' => $loanOfficer->user->email,
                'message'         => "Loan {$loan->application_number} for "
                    . "{$member->user->name} in group {$group->name} "
                    . "has expired. The 24-hour window passed without disbursement. "
                    . "Please assist the member to reapply at the next meeting.",
                'notifiable_type' => Loan::class,
                'notifiable_id'   => $loan->id,
                'status'          => 'pending',
            ]);

            $this->line("Expired loan: {$loan->application_number} — {$member->user->name}");
        }

        $this->info("Expired {$expiredLoans->count()} loan(s) and queued notifications.");
    }
}
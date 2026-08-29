<?php

namespace App\Listeners;

use App\Events\RepaymentDue;
use App\Jobs\SendEmailJob;
use App\Jobs\SendSmsJob;
use App\Models\Loan;
use App\Models\Notification;

class SendRepaymentDueNotification
{
    public function handle(RepaymentDue $event): void
    {
        $loan   = $event->loan;
        $advice = $event->advice;
        $member = $loan->groupMember;

        $message = "Dear {$member->user->name}, your loan repayment of KES "
            . number_format($advice->amount_due)
            . " (Week {$advice->week_number} of {$loan->duration_weeks}) "
            . "is due on {$advice->due_date}. "
            . "Loan: {$loan->application_number}. "
            . "Outstanding balance: KES " . number_format($loan->outstanding_balance) . ". "
            . "Please ensure you attend your group meeting on that date with your payment.";

        $notification = Notification::create([
            'user_id'         => $member->user_id,
            'type'            => 'repayment_due',
            'channel'         => 'both',
            'recipient_phone' => $member->user->mpesa_number,
            'recipient_email' => $member->user->email,
            'message'         => $message,
            'notifiable_type' => Loan::class,
            'notifiable_id'   => $loan->id,
            'status'          => 'pending',
        ]);

        SendSmsJob::dispatch($notification)->onQueue('sms');
        SendEmailJob::dispatch($notification, 'LendWise — Repayment Reminder')
            ->onQueue('email');
    }
}
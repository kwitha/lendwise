<?php

namespace App\Listeners;

use App\Events\LoanDisbursed;
use App\Jobs\SendEmailJob;
use App\Jobs\SendSmsJob;
use App\Models\Notification;

class SendLoanDisbursedNotification
{
    public function handle(LoanDisbursed $event): void
    {
        $loan   = $event->loan;
        $member = $loan->groupMember;

        $message = "Dear {$member->user->name}, your loan of KES "
            . number_format($loan->amount)
            . " ({$loan->application_number}) has been disbursed to your M-Pesa "
            . "{$member->user->mpesa_number}. "
            . "Total repayable: KES " . number_format($loan->total_repayable)
            . " in {$loan->duration_weeks} weekly installments of KES "
            . number_format($loan->weekly_installment)
            . ". First payment due: {$loan->start_date}. "
            . "Thank you for choosing LendWise.";

        $notification = Notification::create([
            'user_id'         => $member->user_id,
            'type'            => 'loan_disbursed',
            'channel'         => 'both',
            'recipient_phone' => $member->user->mpesa_number,
            'recipient_email' => $member->user->email,
            'message'         => $message,
            'notifiable_type' => Loan::class,
            'notifiable_id'   => $loan->id,
            'status'          => 'pending',
        ]);

        // Dispatch to queues
        SendSmsJob::dispatch($notification)->onQueue('sms');
        SendEmailJob::dispatch($notification, 'LendWise — Loan Disbursed')
            ->onQueue('email');
    }
}
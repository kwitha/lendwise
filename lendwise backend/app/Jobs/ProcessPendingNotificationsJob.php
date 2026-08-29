<?php

namespace App\Jobs;

use App\Models\Notification;
use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Bus\Dispatchable;
use Illuminate\Queue\InteractsWithQueue;
use Illuminate\Queue\SerializesModels;
use Illuminate\Support\Facades\Log;

class ProcessPendingNotificationsJob implements ShouldQueue
{
    use Dispatchable, InteractsWithQueue, Queueable, SerializesModels;

    public function handle(): void
    {
        $pending = Notification::where('status', 'pending')
            ->latest()
            ->take(100)
            ->get();

        if ($pending->isEmpty()) {
            Log::info('No pending notifications to process.');
            return;
        }

        foreach ($pending as $notification) {
            // Dispatch SMS job
            if (in_array($notification->channel->value, ['sms', 'both'])) {
                SendSmsJob::dispatch($notification)
                    ->onQueue('sms');
            }

            // Dispatch email job
            if (in_array($notification->channel->value, ['email', 'both'])) {
                SendEmailJob::dispatch(
                    $notification,
                    $this->subjectFromType($notification->type->value)
                )->onQueue('email');
            }
        }

        Log::info("Dispatched {$pending->count()} pending notifications to queue.");
    }

    private function subjectFromType(string $type): string
    {
        return match ($type) {
            'loan_disbursed'      => 'LendWise — Loan Disbursed',
            'loan_approved'       => 'LendWise — Loan Approved',
            'loan_rejected'       => 'LendWise — Loan Rejected',
            'repayment_due'       => 'LendWise — Repayment Reminder',
            'repayment_received'  => 'LendWise — Repayment Received',
            'arrears_recorded'    => 'LendWise — Arrears Recorded',
            'arrears_cleared'     => 'LendWise — Arrears Cleared',
            'withdrawal_approved' => 'LendWise — Withdrawal Approved',
            'withdrawal_completed'=> 'LendWise — Withdrawal Completed',
            'meeting_reminder'    => 'LendWise — Meeting Reminder',
            default               => 'LendWise Notification',
        };
    }
}
<?php

namespace App\Console\Commands;

use App\Events\RepaymentDue;
use App\Models\LoanPaymentAdvice;
use Illuminate\Console\Command;

class CheckOverdueRepayments extends Command
{
    protected $signature   = 'lendwise:check-repayments';
    protected $description = 'Send repayment reminders for loans due today';

    public function handle(): void
    {
        $this->info('Checking for repayments due today...');

        // Find all payment advice rows due today that are still pending
        $dueToday = LoanPaymentAdvice::where('due_date', today())
            ->where('status', 'pending')
            ->with(['loan.groupMember.user'])
            ->get();

        if ($dueToday->isEmpty()) {
            $this->info('No repayments due today.');
            return;
        }

        $count = 0;
        foreach ($dueToday as $advice) {
            $loan = $advice->loan;

            // Skip if loan is not active
            if ($loan->status !== 'active') continue;

            // Fire event — listener handles notification
            RepaymentDue::dispatch($loan, $advice);
            $count++;
        }

        $this->info("Sent repayment reminders for {$count} loan(s).");
    }
}
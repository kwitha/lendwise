<?php

namespace App\Events;

use App\Models\Loan;
use App\Models\LoanPaymentAdvice;
use Illuminate\Broadcasting\InteractsWithSockets;
use Illuminate\Foundation\Events\Dispatchable;
use Illuminate\Queue\SerializesModels;

class RepaymentDue
{
    use Dispatchable, InteractsWithSockets, SerializesModels;

    public function __construct(
        public readonly Loan $loan,
        public readonly LoanPaymentAdvice $advice
    ) {}
}
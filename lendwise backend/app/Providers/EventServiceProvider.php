<?php

namespace App\Providers;

use App\Events\LoanDisbursed;
use App\Events\RepaymentDue;
use App\Listeners\SendLoanDisbursedNotification;
use App\Listeners\SendRepaymentDueNotification;
use Illuminate\Foundation\Support\Providers\EventServiceProvider as ServiceProvider;

class EventServiceProvider extends ServiceProvider
{
    protected $listen = [
        LoanDisbursed::class => [
            SendLoanDisbursedNotification::class,
        ],
        RepaymentDue::class => [
            SendRepaymentDueNotification::class,
        ],
    ];

    public function boot(): void {}

    public function shouldDiscoverEvents(): bool
    {
        return false;
    }
}
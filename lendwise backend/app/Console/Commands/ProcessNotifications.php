<?php

namespace App\Console\Commands;

use App\Jobs\ProcessPendingNotificationsJob;
use Illuminate\Console\Command;

class ProcessNotifications extends Command
{
    protected $signature   = 'lendwise:process-notifications';
    protected $description = 'Process all pending notifications in the queue';

    public function handle(): void
    {
        $this->info('Processing pending notifications...');
        ProcessPendingNotificationsJob::dispatch();
        $this->info('Notifications dispatched to queue.');
    }
}
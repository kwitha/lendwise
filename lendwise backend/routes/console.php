<?php

use Illuminate\Support\Facades\Schedule;

// Process pending notifications every 5 minutes
Schedule::command('lendwise:process-notifications')
    ->everyFiveMinutes()
    ->withoutOverlapping()
    ->runInBackground();

// Check for repayments due today — runs at 7am every day
Schedule::command('lendwise:check-repayments')
    ->dailyAt('07:00')
    ->withoutOverlapping()
    ->runInBackground();

// Check for expired loans every hour
Schedule::command('lendwise:check-expired-loans')
    ->hourly()
    ->withoutOverlapping()
    ->runInBackground();
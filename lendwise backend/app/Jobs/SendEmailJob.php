<?php

namespace App\Jobs;

use App\Models\Notification;
use App\Services\EmailService;
use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Bus\Dispatchable;
use Illuminate\Queue\InteractsWithQueue;
use Illuminate\Queue\SerializesModels;
use Illuminate\Support\Facades\Log;

class SendEmailJob implements ShouldQueue
{
    use Dispatchable, InteractsWithQueue, Queueable, SerializesModels;

    public int $tries   = 3;
    public int $backoff = 60;

    public function __construct(
        private Notification $notification,
        private string $subject = 'LendWise Notification'
    ) {}

    public function handle(EmailService $emailService): void
    {
        if ($this->notification->status === 'sent') {
            return;
        }

        if (!$this->notification->recipient_email) {
            $this->notification->update([
                'status'         => 'failed',
                'failure_reason' => 'No email address provided.',
            ]);
            return;
        }

        $result = $emailService->send(
            $this->notification->recipient_email,
            $this->subject,
            $this->notification->message
        );

        if ($result['success']) {
            $this->notification->update([
                'status'         => 'sent',
                'sent_at'        => now(),
                'failure_reason' => null,
            ]);

            Log::info('Email sent successfully', [
                'notification_id' => $this->notification->id,
                'email'           => $this->notification->recipient_email,
            ]);

        } else {
            if ($this->attempts() >= $this->tries) {
                $this->notification->update([
                    'status'         => 'failed',
                    'failure_reason' => $result['error'] ?? 'Email delivery failed after retries.',
                ]);
            } else {
                throw new \Exception($result['error'] ?? 'Email delivery failed.');
            }
        }
    }

    public function failed(\Throwable $exception): void
    {
        $this->notification->update([
            'status'         => 'failed',
            'failure_reason' => $exception->getMessage(),
        ]);
    }
}
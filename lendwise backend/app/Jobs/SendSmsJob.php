<?php

namespace App\Jobs;

use App\Models\Notification;
use App\Services\SmsService;
use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Bus\Dispatchable;
use Illuminate\Queue\InteractsWithQueue;
use Illuminate\Queue\SerializesModels;
use Illuminate\Support\Facades\Log;

class SendSmsJob implements ShouldQueue
{
    use Dispatchable, InteractsWithQueue, Queueable, SerializesModels;

    // Retry 3 times before marking as failed
    public int $tries = 3;

    // Wait 60 seconds between retries
    public int $backoff = 60;

    public function __construct(
        private Notification $notification
    ) {}

    public function handle(SmsService $smsService): void
    {
        // Skip if already sent
        if ($this->notification->status === 'sent') {
            return;
        }

        // Skip if no phone number
        if (!$this->notification->recipient_phone) {
            $this->notification->update([
                'status'         => 'failed',
                'failure_reason' => 'No phone number provided.',
            ]);
            return;
        }

        $result = $smsService->send(
            $this->notification->recipient_phone,
            $this->notification->message
        );

        if ($result['success']) {
            $this->notification->update([
                'status'                 => 'sent',
                'sent_at'                => now(),
                'sms_provider_reference' => $result['reference'] ?? null,
                'failure_reason'         => null,
            ]);

            Log::info('SMS sent successfully', [
                'notification_id' => $this->notification->id,
                'phone'           => $this->notification->recipient_phone,
                'reference'       => $result['reference'] ?? null,
            ]);

        } else {
            // On final retry — mark as failed
            if ($this->attempts() >= $this->tries) {
                $this->notification->update([
                    'status'         => 'failed',
                    'failure_reason' => $result['error'] ?? 'SMS delivery failed after retries.',
                ]);

                Log::error('SMS failed after all retries', [
                    'notification_id' => $this->notification->id,
                    'phone'           => $this->notification->recipient_phone,
                    'error'           => $result['error'] ?? 'Unknown error',
                ]);
            } else {
                // Re-throw to trigger retry
                throw new \Exception($result['error'] ?? 'SMS delivery failed.');
            }
        }
    }

    public function failed(\Throwable $exception): void
    {
        $this->notification->update([
            'status'         => 'failed',
            'failure_reason' => $exception->getMessage(),
        ]);

        Log::error('SMS job failed', [
            'notification_id' => $this->notification->id,
            'error'           => $exception->getMessage(),
        ]);
    }
}
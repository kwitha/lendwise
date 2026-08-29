<?php

namespace App\Services;

use AfricasTalking\SDK\AfricasTalking;
use Illuminate\Support\Facades\Log;

class SmsService 
{
    private $sms;

    public function __construct() 
    {
        $at     = new AfricasTalking(
            config('services.africastalking.username'),
            config('services.africastalking.api_key')
        );
        $this->sms = $at->sms();
    }

    public function send(string $phone, string $message): array 
    {
        try {
            $phone  = $this->formatPhone($phone);
            $result = $this->sms->send([
                'to'      => $phone,
                'message' => $message,
                'from'    => config('services.africastalking.sender_id', 'LendWise'),
            ]);

            return [
                'success'   => true,
                'provider'  => 'africastalking',
                'reference' => $result['SMSMessageDate']['Recipients'][0]['messageId'] ?? null,
                'status'    => $result['SMSMessageData']['Recipients'][0]['status'] ?? 'sent',
            ];
        } catch (\Exception $e) {
            Log::error('SMS sending failed', [
                'phone'  => $phone,
                'message'=> $message,
                'error'  => $e->getMessage(),  
            ]);

            return [
                'success' => false,
                'error'   => $e->getMessage(),
            ];
        }
    }  
    
    public function sendBulk(array $phones, string $message): array 
    {
        $results = [];
        foreach ($phones as $phone) {
            $results[$phone] = $this->send($phone, $message);
        }
        return $results;
    }

    private function formatPhone(string $phone): string 
    {
        $phone = preg_replace('/\s+/', '', $phone);

        if (str_starts_with($phone, '0')) {
            return '+254' . substr($phone, 1);
        }

        if (str_starts_with($phone, '254')) {
            return '+' . $phone;
        }
        if (!str_starts_with($phone, '+')) {
            return '+254' . $phone;
        }
        return $phone;
    }
}
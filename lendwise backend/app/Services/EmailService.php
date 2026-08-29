<?php 

namespace App\Services;

use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Mail;

class EmailService 
{
    public function send(string $to,string $subject,string $message): array 
    {
    try {
        Mail::html($this->buildEmailBody($subject, $message),
            function ($mail) use ($to, $subject) {
                $mail->to($to)
                    ->subject($subject)
                    ->from(config('mail.from.address', 'noreply@lendwise.com'),
                           config('mail.from.name', 'LendWise'));
            
            }
            );
            return ['success' => true];
    } catch (\Exception $e) {
        Log::error('Email sending failed', [
            'to'       => $to,
            'subject'  => $subject,
            'error'    => $e->getMessage(),
        ]);

        return [
            'success'  => false,
            'error'    => $e->getMessage(),
        ];
    }
}

public function sendBulk(array $recipients, string $subject, string $message): array 
{
    $results = [];
    foreach  ($recipients as $email) {
        $results[$email] = $this->send($email,$subject,$message);
    }
    return $results;
}

private function buildEmailBody(string $subject, string $message): string
{
    return "
     <!DOCTYPE html>
        <html>
        <head>
            <meta charset='UTF-8'>
            <meta name='viewport' content='width=device-width, initial-scale=1.0'>
            <title>{$subject}</title>
            <style>
                body {
                    font-family: Arial, sans-serif;
                    background-color: #f4f4f4;
                    margin: 0;
                    padding: 0;
                }
                .container {
                    max-width: 600px;
                    margin: 40px auto;
                    background: #ffffff;
                    border-radius: 8px;
                    overflow: hidden;
                    box-shadow: 0 2px 8px rgba(0,0,0,0.1);
                }
                .header {
                    background-color: #1F4E79;
                    color: #ffffff;
                    padding: 24px 32px;
                    font-size: 22px;
                    font-weight: bold;
                    letter-spacing: 1px;
                }
                .body {
                    padding: 32px;
                    color: #333333;
                    font-size: 15px;
                    line-height: 1.7;
                }
                .footer {
                    background-color: #f4f4f4;
                    padding: 16px 32px;
                    font-size: 12px;
                    color: #888888;
                    text-align: center;
                    border-top: 1px solid #dddddd;
                }
            </style>
        </head>
        <body>
            <div class='container'>
                <div class='header'>LendWise</div>
                <div class='body'>
                    <p>{$message}</p>
                </div>
                <div class='footer'>
                    &copy; " . date('Y') . " LendWise Microfinance.
                    Empowering Entrepreneurs. Building Communities.
                    <br>
                    This is an automated message. Please do not reply.
                </div>
            </div>
        </body>
        </html>";
    }
}
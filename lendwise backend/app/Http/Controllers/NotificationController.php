<?php

namespace App\Http\Controllers;

use App\Http\Requests\Notification\SendNotificationRequest;
use App\Models\Group;
use App\Models\Notification;
use App\Models\User;
use App\Services\EmailService;
use App\Services\SmsService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class NotificationController extends Controller
{
    public function __construct(
        private SmsService    $smsService,
        private EmailService  $emailService
    ) {}

    public function index(Request $request): JsonResponse
    {
        $user  = $request->user();
        $query = Notification::where('user_id', $user->id)
            ->latest();

        if ($request->has('type')) {
            $query->where('type', $request->type);
        }
        
        if ($request->has('status')) {
            $query->where('status', $request->status);
        }

        if ($request->has('channel')) {
            $query->where('channel', $request->channel);
        }

        $notifications = $query->paginate(20);

        return response()->json([
            'notifications'  => $notifications,
            'unread_count'   => Notification::where('user_id', $user->id)
                  ->where('status', 'pending')
                  ->count(), 
        ], 200);
    }

    public function show(Request $request, Notification $notification): JsonResponse
    {
        if ($notification->user_id !== $request->user()->id) {
            return response()->json([
                'message' => 'You can only view your own notifications.',
            ], 403);
        }
        return response()->json([
            'notification' => $notification,
        ], 200);
    }

    public function send(SendNotificationRequest $request): JsonResponse
    {
        return DB::transaction(function () use ($request) {
            $recipients = collect();

            if ($request->group_id) {
                $group      = Group::with('members.user')->findOrFail($request->group_id);
                $recipients = $group->members()
                      ->where('status','active')
                      ->with('user')
                      ->get()
                      ->pluck('user');
            } else {
                $recipients = User::whereIn('id', $request->recipient_ids)->get();
            }

            if ($recipients->isEmpty()) {
                return response()->json([
                    'message'  => 'No recipients found.',
                ],422);
            }

            $results      = [];
            $successCount = 0;
            $failCount    = 0;

            foreach ($recipients as $user) {
                $smsResult   = null;
                $emailResult = null;

                if (in_array($request->channel, ['sms', 'both']) && $user->mpesa_number)
                    {
                        $smsResult = $this->smsService->send(
                            $user->mpesa_number,
                            $request->message
                        );
                    }

                    if (in_array($request->channel, ['email', 'both']) && $user->email)
                        {
                            $emailResult = $this->emailService->send(
                                $user->email,
                                'LendWise Notification',
                                $request->message
                            );
                        }

                        $sent = ($smsResult['success'] ?? false) || ($emailResult['success'] ?? false);

                        $sent ? $successCount++ : $failCount++;

                        Notification::create([
                            'user_id'         => $user->id,
                            'type'            => $request->type,
                            'channel'         => $request->channel,
                            'recipient_phone' => $user->mpesa_number,
                            'recipient_email' => $user->email,
                            'message'         => $request->message,
                            'status'          => $sent ? 'sent' : 'failed',
                            'sent_at'         => $sent ? now() : null,
                            'failure_reason'  => !$sent ? ($smsResult['error'] ?? $emailResult['error'] ?? 'Unknown error') : null,
                            'sms_provider_reference' => $smsResult['reference'] ?? null,
                        ]);
                        $results[] = [
                            'user'   => $user->name,
                            'sent'   => $sent,
                            'sms'    => $smsResult,
                            'email'  => $emailResult,
                        ];
            }

            return response()->json([
                'message'    => "Notification sent to {$successCount} recipient(s).",
                'total'      => $recipients->count(),
                'success_count' => $successCount,
                'fail_count'    => $failCount,
                'results'       => $results,    
            ],200);
        });
    }

    public function processPending(Request $request): JsonResponse
    {
        if ($request->user()->role->value !== 'admin') 
            {
                return response()->json([
                    'message' => 'Only admin can process the notification queue.',
                ], 403);
            }

            $pending = Notification::where('status', 'pending')
                ->with('user')
                ->latest()
                ->take(100)
                ->get();

            if ($pending->isEmpty()) {
                return response()->json([
                    'message' => 'No pending notifications to process.',
                ],200);
            }  
            
            $successCount = 0;
            $failCount    = 0;

            foreach ($pending as $notification) {
                $sent = false;

                try {
                    if (in_array($notification->channel, ['sms', 'both']) && $notification->recipient_phone)
                        {
                            $smsResult = $this->smsService->send(
                                $notification->recipient_phone,
                                $notification->message
                            );

                            if ($smsResult['success']) {
                                $sent = true;
                                $notification->update([
                                    'sms_provider_reference' => $smsResult['reference'] ?? null,
                                ]);
                            }
                        }

                        if (in_array($notification->channel, ['email', 'both']) && $notification->recipient_email)
                            {
                                $emailResult = $this->emailService->send(
                                    $notification->recipient_email,
                                    'LendWise Notification',
                                    $notification->message
                                );

                                if ($emailResult['success']) {
                                    $sent = true;
                                }
                            }

                            $notification->update([
                                'status'     => $sent ? 'sent' : 'failed',
                                'sent_at'    => $sent ? now() : null,
                            ]);

                            $sent ? $successCount++ : $failCount++;
                } catch (\Exception $e) {
                    $notification->update([
                        'status'         => 'failed',
                        'failure_reason' =>  $e->getMessage(),
                    ]);
                    $failCount++;
                }
            }

            return response()->json([
                'message'       => "Processed {$pending->count()} notification(s).",
                'success_count' => $successCount,
                'fail_count'    => $failCount,
            ],200);
    }

    public function retry(Request $request, Notification $notification): JsonResponse
    {
        if ($request->user()->role->value !== 'admin' ) {
            return response()->json([
                'message' => 'Only admin can retry notifications.',
            ], 403);
        }

        if ($notification->status !== 'failed') {
            return response()->json([
                'message' => "Only failed notifications can be retried. "
                      . "Current status: {$notification->status}.",
            ], 422);
        }

        $sent = false;

        if (in_array($notification->channel, ['sms', 'both']) && $notification->recipient_phone)
            {
                $smsResult = $this->smsService->send(
                    $notification->recipient_phone,
                    $notification->message
                );

                if ($smsResult['success']) {
                    $sent = true;
                    $notification->update([
                        'sms_provider_reference' 
                    ]);
                }
            }

            if (in_array($notification->channel, ['email', 'both']) && $notification->recipient_email)
                {
                    $emailResult = $this->emailService->send(
                        $notification->recipient_email,
                        'LendWise Notification',
                        $notification->message
                    );

                    if ($emailResult['success']) {
                        $sent = true;
                    }
                }

            $notification->update([
                'status'     => $sent ? 'sent' : 'failed',
                'sent_at'    => $sent ? now() : null,
                'failure_reason' => $sent ? null : 'Retry failed.',
            ]);

            return response()->json([
                'message' => $sent 
                    ? 'Notification resent successfully.'
                    : 'Retry failed. Notification still could not be delivered.',
                'notification' => $notification->fresh(),        
            ], 200);
        }

        public function dashboard(Request $request): JsonResponse
        {
            if ($request->user()->role->value !== 'admin') {
                return response()->json([
                    'message' => 'Only admin can view the notification dashboard.',
                ], 403);
            }

            $total   = Notification::count();
            $sent    = Notification::where('status', 'sent')->count();
            $failed  = Notification::where('status', 'failed')->count();
            $pending = Notification::where('status', 'pending')->count();

            $failedBySms = Notification::where('status', 'failed')
                ->whereIn('channel', ['sms', 'both'])->count();
            $failedByEmail = Notification::where('status', 'failed')
                 ->whereIn('channel', ['email', 'both'])->count();

            $recentFailures = Notification::where('status', 'failed')
                  ->with('user:id,name,email')
                  ->latest()
                  ->take(10)
                  ->get()
                  ->map(fn($n) => [
                    'id'             => $n->id,
                    'user'           => $n->user->name,
                    'type'           => $n->type,
                    'channel'        => $n->channel,
                    'message'        => substr($n->message, 0, 80) . '...',
                    'failure_reason' => $n->failure_reason,
                    'created_at'     => $n->created_at,
                  ]);
            $byType = Notification:: selectRaw('type, count(*) as total')
                ->groupBy('type')
                ->get()
                ->pluck('total','type');
            
            return response()->json([
                'summary'  => [
                    'total'  => $total,
                    'sent'   => $sent,
                    'failed' => $failed,
                    'pending'=> $pending,
                    'delivery_rate' => $total > 0
                        ? round(($sent / $total) * 100, 1) . '%'
                        : '0%',  
                ],
                'failed_by_channel' => [
                    'sms'  => $failedBySms,
                    'email'=> $failedByEmail, 
                ],
                'by_type'         => $byType,
                'recent_failures' => $recentFailures,
            ], 200);    
        }

        public function sendMeetingReminder(Request $request,Group $group): JsonResponse
        {
            if (!in_array($request->user()->role->value, ['admin', 'loan_officer'])) {
                return response()->json([
                    'message'   => 'Only admin or loan officer can send meeting reminders.',
                ], 403);
            }

            $nextMeeting = $group->meetings()
                 ->where('meeting_date', '>=', today())
                 ->where('status', 'scheduled')
                 ->orderBy('meeting_date')
                 ->first();
                
            if (!$nextMeeting) {
                return response()->json([
                    'message' => 'No upcoming scheduled meeting found for this group.',
                ], 422);
            }
            
            $members = $group->members()
                ->where('status', 'active')
                ->with([
                    'user',
                    'loans' => fn($q) => $q->where('status', 'active')
                        ->with(['paymentAdvice' => fn($q) => $q
                            ->where('due_date', $nextMeeting->meeting_date)
                            ->where('status', 'pending')]),
                ])
                ->get();
            $results      = [];
            $successCount = 0; 
            
            foreach ($members as $member) {
                $dueRepayment = $member->loans->first()?->paymentAdvice->first();

                $message = "Dear {$member->user->name}, "
                    . "your LendWise group {$group->name} meeting is on "
                    . "{$nextMeeting->meeting_date}. "
                    . "Remember to bring your minimum savings of KES 100.";
                
                if ($dueRepayment) {
                    $message .= " You also have a loan repayment of KES " 
                        . number_format($dueRepayment->amount_due)
                        . "due on this datex.";
                }   
                
                $message  .= " Attendance is mandatory.";

                $notification = Notification::create([
                    'user_id'         => $member->user_id,
                    'type'            => 'meeting_reminder',
                    'channel'         => 'both',
                    'recipient_phone' => $member->user->mpesa_number,
                    'recipient_email' => $member->user->email,
                    'message'         => $message,
                    'status'          => 'pending',
                    'notifiable_type' => Group::class,
                    'notifiable_id'   => $group->id,
                ]);

                $smsResult = $this->smsService->send(
                    $member->user->mpesa_number,
                    $message
                );

                $emailResult = $this->emailService->send(
                    $member->user->email,
                    "Meeting Reminder - {$group->name}",
                    $message
                );

                $sent = ($smsResult['success'] ?? false) || ($emailResult['success'] ?? false);
                $notification->update([
                    'status'  => $sent ? 'sent' : 'failed',
                    'sent_at' => $sent ? now() : null,
                ]);

                $sent ? $successCount++ : null;

                $results[] = [
                    'member'            => $member->user->name,
                    'sent'              => $sent,
                    'has_repayment_due' => (bool) $dueRepayment,
                    'repayment_amount'  => $dueRepayment?->amount_due,
                ];
            }
            return response()->json([
                'message'      => "Meeting reminder sent to {$successCount} memeber(s).",
                'meeting_date' => $nextMeeting->meeting_date,
                'total_members' => $members->count(),
                'sent_count'  => $successCount,
                'results'     => $results,  
            ],200);
        }
    }


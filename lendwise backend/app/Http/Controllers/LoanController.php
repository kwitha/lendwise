<?php

namespace App\Http\Controllers;

use App\Http\Requests\Loan\DisburseLoanRequest;
use App\Http\Requests\Loan\StoreLoanRequest;
use App\Models\Arrear;
use App\Models\Group;
use App\Models\GroupMember;
use App\Models\Loan;
use App\Models\LoanApproval;
use App\Models\LoanPaymentAdvice;
use App\Models\Meeting;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Notifications\Notification;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class LoanController extends Controller
{
    public function index(Request $request,Group $group):JsonResponse
    {
        $user = $request->user();

        $activeMembers = $group->members()
            ->where('status','active')
            ->with([
                'user:id,name,mpesa_number',
                'loans' => fn($q) => $q->whereIn('status', ['pending','approved','active'])
                    ->with('paymentAdvice'),
            ])
            ->get();

            $nextMeeting = $group->meetings()
               ->where('meeting_date','>',now())
               ->orderBy('meeting_date')
               ->first();
             
            $withLoans = [];
            $withoutLoans = [];
            
            foreach ($activeMembers as $member) {
                $activeLoan = $member->loans->first();

                if ($activeLoan) {
                    $nextAdvice = $activeLoan->paymentAdvice
                         ->whereIn('status', ['pending','partially_paid'])
                         ->sortBy('week_number')
                         ->first();

                    $withLoans[] = [
                        'member_id' => $member->id,
                        'member_name' => $member->user->name,
                        'group_role' => $member->group_role,
                        'total_savings' => $member->total_savings,
                        'loan' => [
                            'application_number' => $activeLoan->application_number,
                            'circle' => $activeLoan->circle,
                            'amount' => $activeLoan->amount,
                            'total_repayable' => $activeLoan->total_repayable,
                            'weekly_installment' => $activeLoan->weekly_installment,
                            'total_paid' => $activeLoan->total_paid,
                            'outstanding_balance' => $activeLoan->outstanding_balance,
                            'duration_weeks' => $activeLoan->duration_weeks,
                            'start_date' => $activeLoan->start_date,
                            'end_date' => $activeLoan->end_date,
                            'status' => $activeLoan->status,
                            'weeks_completed' => $activeLoan->paymentAdvice
                                 ->where('status','paid')->count(),
                            'weeks_remaining' => $activeLoan->paymentAdvice
                                ->whereIn('status',['pending','partially_paid'])->count(),
                            'next_due' => $nextAdvice ? [
                                'week_number' => $nextAdvice->week_number,
                                'due_date' => $nextAdvice->due_date,
                                'amount_due' => $nextAdvice->amount_due,
                            ] : null,        
                        ],
                    ];     
                } else {
                    $withoutLoans[] = [
                        'member_id' => $member->id,
                        'member_name' => $member->user->name,
                        'group_role' => $member->group_role,
                        'total_savings' => $member->total_savings,
                        'current_circle' => $member->current_circle,
                        'qualifies_circle1' => $member->total_savings >=500,
                        'qualifies_circle2' => $member->total_savings >=600 && $member->current_circle >= 2,
                    ];
                }
            }

            $isTreasurerRole = in_array($user->role->value,[
                'admin','loan_officer','chairperson','treasurer','secretary',
            ]);

            $response = [
                'group' => $group->only('id','name','circle_level','has_arrears'),
                'next_meeting_date' => $nextMeeting?->meeting_date,
                'members_with_loans' => $withLoans,
                'members_without_loans' => $withoutLoans,
                'summary' => [
                    'total_active_members' => $activeMembers->count(),
                    'members_with_loans' => count($withLoans),
                    'members_without_loans' => count($withoutLoans),
                ],
            ];

            if ($isTreasurerRole) {
                $allLoans = $activeMembers->pluck('loans')->flatten();
                $response['financial_summary'] = [
                    'total_outstanding' => $allLoans->sum('outstanding_balance'),
                    'total_disbursed' => $allLoans->sum('amount'),
                    'total_collected' => $allLoans->sum('total_paid'),
                    'total_arrears' => $allLoans->sum('total_arrears'),
                    'loans_in_arrears' => $allLoans->where('total_arrears','>',0)->count(),
                ];
            }

            return response()->json($response,200);
    }

    public function store(StoreLoanRequest $request,Group $group):JsonResponse
    {
        $meeting = Meeting::where('group_id',$group->id)
            ->where('status','in_progress')
            ->first();

        if (!$meeting) {
            return response()->json([
                'message' => 'No meeting is currently in progress for this group.'
                   . 'A loan can only be applied for during an active meeting.',
            ],422);
        } 
        
        if (!$meeting->disbursement_allowed) {
            return response()->json([
                'message' => 'Loan disbursement is blocked.'
                    . 'Not all members have saved at this meeting.',
            ],422);
        }

        if ($group->has_arrears) {
            return response()->json([
                'message' => 'This group has outstanding arrears.'
                   . 'All arrears must be cleared before new loans can be issued.',
            ],422);
        }

        $member = GroupMember::findOrFail($request->group_member_id);

        if ($member->group_id !== $group->id) {
            return response()->json([
                'message' => 'Member does not belong to this group.',
            ],404);
        }

        if ($member->status !== 'active') {
            return response()->json([
                'message' => 'Only active members can apply for loans.',
            ],422);
        }

        $hasActiveLoan = Loan::where('group_member_id', $member->id)
              ->whereIn('status',['pending','approved','disbursed','active'])
              ->exists();

              if ($hasActiveLoan) {
                return response()->json([
                    'message' => 'This member already has an active loan.'
                        . 'A member can only hold one loan at a time.',
                ],422);
              }

              $circle = $request->circle;
              $amount = $request->amount;
              $durationWeeks =$request->duration_weeks;

              if ($circle == 1) {
                if ($member->total_savings <500) {
                    return response()->json([
                        'message' => "Member does not qualify for Circle 1."
                            . "Minimum savings required: KES 500. "
                            . "Current savings: KES {$member->total_savings}.",
                    ],422);
                }

                $memberCount = $group->members()->where('status','active')->count();
                if ($memberCount < 5) {
                    return response()->json([
                        'message' => "Group needs at least 5 active members for Circle 1 loans."
                              . "Current members: {$memberCount}.",
                    ],422);
                }

                if ($durationWeeks !== 4) {
                    return response()->json([
                        'message' => 'Circle 1 loans must have a duration of 4 weeks.',
                    ], 422);
                }
              }

              if ($circle == 2) {
                if ($member->current_circle < 2) {
                    return response()->json([
                        'message' => 'Member has not completed Circle 1.'
                               . 'Circle 1 must be completed with zero arrears before applying for Circle 2.',
                    ],422);
                }

                if ($member->total_savings < 600) {
                    return response()->json([
                        'message' => "Member does not qualify for Circle 2."
                             . "Minimum savings required: KES 600. "
                             . "Current savings: KES {$member->total_savings}. "
                    ],422);
                }

                $memberCount = $group->members()->where('status', 'active')->count();
                if ($memberCount < 6) {
                    return response()->json([
                        'message' => "Group needs at least 6 active members for Circle 2 loans. "
                              . "Current members: {$memberCount}.",
                    ], 422);
                }

                if (!$member->circle2_first_application_done &&  $durationWeeks !== 6) {
                    return response()->json([
                        'message' => 'First Circle 2 application must be for 6 weeks.',
                    ], 422);
                }

                if ($member->circle2_first_application_done && !in_array($durationWeeks, [4,6])) {
                    return response()->json([
                        'message' => 'Circle 2 repeat application must be 4 or 6 weeks.',
                    ], 422);
                }
              }

              return DB::transaction(function () use ($request,$group,$member,$meeting,$circle,$amount,$durationWeeks) {
                $interestRate = $this->getInterestRate($circle,$durationWeeks,$member);
                $totalRepayable = $amount + ($amount * $interestRate / 100);
                $rawInstallment = $totalRepayable / $durationWeeks;
                $weeklyInstallment = $this->roundInstallment($amount, $rawInstallment);

                $loan = Loan::create([
                    'application_number' => $this->generateApplicationNumber(),
                    'group_member_id' => $member->id,
                    'applied_at_meeting_id' => $meeting->id,
                    'circle' => $circle,
                    'amount' => $amount,
                    'duration_weeks' => $durationWeeks,
                    'interest_rate' => $interestRate,
                    'total_repayable' => $totalRepayable,
                    'weekly_installment' => $weeklyInstallment,
                    'outstanding_balance' => $totalRepayable,
                    'is_circle2_first_application' => $circle == 2 && !$member->circle2_first_application_done,
                    'status' =>'pending',
                ]);

                $approvals = [];

                $allMembers = $group->member()
                    ->where('status','active')
                    ->with('user')
                    ->get();

                    foreach ($allMembers as $groupMember) {
                        $approvals[] = [
                            'loan_id' => $loan->id,
                            'approver_id' => $groupMember->user_id,
                            'approver_role' => $groupMember->group_role,
                            'status' => 'pending',
                            'created_at' => now(),
                            'updated_at' => now(),
                        ];
                    }

                    $approvals[] = [
                        'loan_id' => $loan->id,
                        'approver_id' =>$group->loanOfficer->user_id,
                        'approver_role' => 'loan_officer',
                        'status' => 'pending',
                        'created_at' => now(),
                        'updated_at' => now(),
                    ];

                    $admin = \App\Models\User::where('role','admin')->first();
                    if ($admin) {
                        $approvals[] = [
                            'loan_id' => $loan->id,
                            'approver_id' => $admin->id,
                            'approver_role' =>'admin',
                            'status' => 'pending',
                            'created_at' => now(),
                            'updated_at' => now(),
                        ];
                    }

                    LoanApproval::insert($approvals);

                    return response()->json([
                        'message' => 'Loan application submitted successfully.'
                             . 'Awaiting approval from all group members, loan officer, and admin.',
                        'loan' => $this->formatLoan($loan->fresh()->load([
                            'groupMember. user',
                            'approvals.approver',
                        ]), $request->user()),
                        'approvals_needed' => count($approvals),
                        'next_step' => 'All members must approve via POST / groups/{group}/loans/{loan}/approve',     
                    ],201);
              });
    }

    public function show(Request $request,Group $group,Loan $loan):JsonResponse
    {
        $this->validateLoanBelongsToGroup($loan,$group);

        $user = $request->user();

        if ($user->role->value === 'member') {
            $member = $group->members()->where('user_id',$user->id)->first();
            if ($loan->group_member_id !== $member?->id) {
                return response()->json([
                    'message' => 'You can only view your own loans.',
                ],403);
            }
        }
        $loan->load([
            'groupMember.user',
            'approvals.approver:id,name,role',
            'paymentAdvice',
            'repayments',
        ]);

        return response()->json([
            'loan' => $this->formatLoan($loan, $user),
        ], 200);
    }

    public function disburse(DisburseLoanRequest $request,Group $group,Loan $loan):JsonResponse
    {
        $this->validateLoanBelongsToGroup($loan,$group);

        if (!in_array($loan->status, ['approved'])) {
            return response()->json([
                'message' => 'Loan cannot be disbursed. '
                    . "Current status: {$loan->status}. "
                    . 'All approvals must be completed before disbursement.',
            ], 422);
        }

        $appliedMeeting = $loan->appliedAtMeeting;

        if (!$appliedMeeting || !$appliedMeeting->closed_at) {
            return response()->json([
                'message' => 'The meeting where this loan was applied has not been closed yet.',
            ],422);
        }

        $disbursementDeadline = Carbon::parse($appliedMeeting->closed_at)->addHours(24);
        $now                  = now();

        if ($now->greaterThan($disbursementDeadline)) {
            $loan->update(['status' => 'expired']);
            $this->sendExpiryNotification($loan, $group);

            return response()->json([
                'message' => 'Disbursement failed. The 24-hour disbursement window has passed.',
                'applied_at_meeting' => $appliedMeeting->meeting_date,
                'meeting_closed_at' => $appliedMeeting->closed_at,
                'disbursement_deadline' => $disbursementDeadline->toDateTimeString(),
                'current_time' => $now->toDateTimeString(),
                'loan_status' => 'expired',
                'next_step' => 'Member must reapply at the  next group meeting.',
            ],422);
        }

        return DB::transaction(function () use ($request,$loan,$group,$disbursementDeadline) {
            $member = $loan->groupMember;
            $meetingDayName = $group->meeting_day->value;
            $nextMeetingDate = Carbon::now()->next($meetingDayName);

            if (carbon::now()->dayOfWeek === Carbon::parse("next {$meetingDayName}")->dayOfWeek) {
                $nextMeetingDate = Carbon::now()->next($meetingDayName);
            }

            $startDate = $nextMeetingDate->copy();
            $endDate = $startDate->copy()->addWeeks($loan->duration_weeks - 1);

            $loan->update([
                'disbursed_at_meeting_id' => null,
                'status' => 'active',
                'start_date' => $startDate->toDateString(),
                'end_date' => $endDate->toDateString(),
                'mpesa_reference' => $request->mpesa_reference,
                'mpesa_sent_at' =>now(),
                'outstanding_balance' => $loan->total_repayable,
            ]);

            $adviceRows = [];
            $currentDate = $startDate->copy();

            for ($week = 1; $week <= $loan->duration_weeks; $week++) {
                $amountDue = $week === $loan->duration_weeks
                   ? round(
                    $loan->total_repayable - ($loan->weekly_installment * ($loan->duration_weeks - 1)),
                    2
                   )
                   : $loan->weekly_installment;

                $adviveRows[] = [
                    'loan_id' => $loan->id,
                    'week_number' => $week,
                    'due_date' =>$currentDate->toDateString(),
                    'amount_due' => $amountDue,
                    'amount_paid' => 0.00,
                    'shortfall' => 0.00,
                    'status' => 'pending',
                    'created_at' => now(),
                    'updated_at' => now(),
                ];
                
                $currentDate->addweek();
            }

            LoanPaymentAdvice::insert($adviceRows);

            if ($loan->circle == 2 && !$member->circle2_first_application_done) {
                $member->update(['circle2_first_application_done' => true]);
            }

            $this->sendDisbursementNotification($loan,$member,$group);

            return response()->json([
                'message' => 'Loan disbursed successfully via  M-pesa.',
                'loan' => [
                    'application_number' => $loan->application_number,
                    'member_name' => $member->user->name,
                    'mpesa_number' => $member->user->mpesa_number,
                    'amount_disbursed' => $loan->amount,
                    'total_repayable' => $loan->total_repayable,
                    'weekly_installment' => $loan->weekly_installment,
                    'start_date' => $loan->start_date,
                    'end_date' => $loan->end_date,
                    'mpesa_reference' => $loan->mpesa_reference,
                    'status' => $loan->status,
                    'disbursement_window' => [
                        'deadline' => $disbursementDeadline->toDateTimeString(),
                        'disbursed_at' => now()->toDateTimeString(),
                        'within_window' => true,
                    ],
                ],
                'payment_schedule' => collect($adviceRows)->map(fn($a) => [
                    'week_number' => $a['week_number'],
                    'due_date' => $a['due_date'],
                    'amount_due' => $a['amount_due'],
                ]),
            ],200);
        });
    }

    public function reapply(StoreLoanRequest $request,Group $group,Loan $expiredLoan):JsonResponse
    {
        $this->validateLoanBelongsToGroup($expiredLoan,$group);

        if ($expiredLoan->status !== 'expired') {
            return response()->json([
                'message' => 'Only expired loans can be reapplied.',
            ],422);
        }

        $meeting = Meeting::where('group_id',$group->id)
            ->where('status','in_progress')
            ->first();

        if (!$meeting) {
            return response()->json([
                'message' => 'No meeting is currently in progress.'
                    . 'Reapplication must happen during an active meeting.',
            ],422);
        }
        
        if (!$meeting->disbursement_allowed) {
            return response()->json([
                'message' => 'Reapplication is blocked. '
                    . 'Not all members have saved at this meeting.',
            ],422);
        }

        $useAutoPopulate = $request->boolean('auto_populate',false);

        if ($useAutoPopulate) {
            $request->merge([
                'group_member_id' => $expiredLoan->group_member_id,
                'circle' => $expiredLoan->circle,
                'amount' => $expiredLoan->amount,
                'duration_weeks' => $expiredLoan->duration_weeks,
            ]);
        }
        return $this->store($request,$group);
    }

    public function pendingDisbursement():JsonResponse
    {
        $loans = Loan::where('status','approved')
            ->with([
                'groupMember.user',
                'groupMember.group.loanOfficer.user',
                'appliedAtMeeting:id,meeting_date,closed_at',
            ])
            ->latest()
            ->get()
            ->map(function ($loan) {
                $closedAt = $loan->appliedAtMeeting?->closed_at;
                $deadline = $closedAt
                   ? Carbon::parse($closedAt)->addHours(24)
                   : null;
                $hoursLeft = $deadline
                   ? max(0,round(now()->diffInMinutes($deadline) / 60,1))
                   : null;
                $isExpiring = $hoursLeft && $hoursLeft <= 4;
                
                return [
                    'id' => $loan->id,
                    'application_number' => $loan->application_number,
                    'member_name' => $loan->groupMember->user->name,
                    'mpesa_number' => $loan->groupMember->user->mpesa_number,
                    'group_name' => $loan->groupMember->group->name,
                    'loan_officer' => $loan->groupMember->group->loanOfficer->user->name,
                    'circle' => $loan->circle,
                    'amount' => $loan->amount,
                    'total_repayable' => $loan->total_repayable,
                    'weekly_installment' => $loan->weekly_installment,
                    'duration_weeks' => $loan->duration_weeks,
                    'interest_rate' => $loan->interest_rate,
                    'applied_at' => $loan->created_at,
                    'meeting_closed_at' => $closedAt,
                    'disbursement_deadline' =>deadline?->toDateTimeString(),
                    'hours_remaining' =>$hoursLeft,
                    'expiring_soon' => $isExpiring,

                ];
            });

            return response()->json([
                'pending_disbursements' => $loans,
                'total' => $loans->count(),
            ],200);
    }

    public function paymentSchedule(Request $request,Group $group,Loan $loan):JsonResponse
    {
        $this->validateLoanBelongsToGroup($loan, $group);
        $user = $request->user();

        if ($user->role->value === 'member') {
            $member = $group->members()->where('user_id',$user->id)->first();
            if ($loan->group_member_id !== $member?->id) {
                return response()->json([
                    'message' => 'You can only view your own loan schedule.',
                ],403);
            }
        }

        $advice = $loan->paymentAdvice()->orderBy('week_number')->get();

        return response()->json([
            'loan' => [
                'application_number' => $loan->application_number,
                'member_name' => $loan->groupMember->user->name,
                'amount' => $loan->amount,
                'total_repayable' => $loan->total_repayable,
                'weekly_installment' => $loan->weekly_installment,
                'start_date' => $loan->start_date,
                'end_date' => $loan->end_date,
                'total_paid' => $loan->total_paid,
                'outstanding_balance' => $loan->outstanding_balance,
                'status' => $loan->status,

            ],
            'payment_schedule' => $advice->map(fn($a) => [
                'week_number' => $a->week_number,
                'due_date' => $a->due_date,
                'amount_due' => $a->amount_due,
                'amount_paid' => $a->amount_paid,
                'shortfall' => $a->shortfall,
                'status' => $a->status,
                'paid_at' => $a->paid_at,
            ]),
        ],200);
    }

    private function getInterestRate(int $circle, int $durationweeks,GroupMember $member):JsonResponse
    {
        if ($circle == 1) return 20.00;
        if (!$member->circle2_first_application_done) return 40.00;
        return $durationweeks == 4 ? 20.00 : 40.00;
    }

    private function roundInstallment(float $amount,int $durationWeeks,float $raw): float
    {
        if ($amount == 10000 && $durationWeeks == 4) {
            return 30000.00;
        }
        return ceil($raw / 50) * 50;
    }

    private function generateApplicationNumber(): string 
    {
        $year = now()->year;
        $count = Loan::whereYear('created_at', $year)->count() + 1;
        return 'LW-' . $year . '-' . str_pad($count,5,'0', STR_PAD_LEFT);
    }

    private function validateLoanBelongsToGroup(Loan $loan,Group $group): void
    {
        if ($loan->groupMember->group_id !== $group->id) {
            abort(response()->json([
                'message' => 'Loan does not belong to this group.',
            ], 404));
        }
    }

    private function sendExpiryNotification(Loan $loan,Group $group): void 
    {
        $member = $loan->groupMember;
        $loanOfficer = $group->loanOfficer;

        Notification::create([
            'user_id' =>$member->user_id,
            'type' => 'loan_rejected',
            'channel' => 'both',
            'recipient_phone' => $member->user->mpesa_number,
            'recipient_email' => $member->user->email,
            'message' => "Dear {$member->user->name}, your loan application "
                 . "{$loan->application_number} of KES " . number_format($loan->amount)
                 . " has expired. The 24-hour disbursement window has passed. "
                 . "Please reapply at your next group meeting.",
            'notifiable_type' => Loan::class,
            'notifiable_id' => $loan->id,
            'status' => 'pending',     
        ]);

        Notification::create([
            'user_id' => $loanOfficer->user_id,
            'type' => 'general',
            'channel' => 'both',
            'recipient_phone' => $loanOfficer->user->phone,
            'recipient_email' => $loanOfficer->user->email,
            'message' => "Loan {$loan->application_number} for "
                . "{$member->user->name} in group {$group->name} has expired. "
                . "The 24-hour disbursement window passed without disbursement. "
                . "Please assist the member to reapply at the next meeting.",
            'notifiable_type' => Loan::class,
            'notifiable_id'  => $loan->id,
            'status' => 'pending',    
        ]);
    }

    private function sendDisbursementNotification(Loan $loan,GroupMember $member,Group $group): void 
    {
        Notification::create([
            'user_id' => $member->user_id,
            'type' => 'loan_disbursed',
            'channel' => 'both',
            'recipient_phone' => $member->user->mpesa_number,
            'recipient_email' => $member->user->email,
            'message' => "Dear {$member->user->name}, your loan of KES "
                 . number_format($loan->amount)
                 . "({$loan->application_number}) has been disbursed to your M-Pesa "
                 . "{$member->user->mpesa_number}. "
                 . "Total repayable: KES " . number_format($loan->total_repayable)
                 . " in {$loan->duration_weeks} weekly installments of KES "
                 . number_format($loan->weekly_installment)
                 . ". First payment due: {$loan->start_date}.",
            'notifiable_type' => Loan::class,
            'notifiable_id' => $loan->id,
            'status' => 'pending',     
        ]);
    }

    private function formatLoan(Loan $loan,$user): array 
    {
        $isTreasurerRole = in_array($user->role->value, [
            'admin','loan_officer','chairperson','treasurer', 'secretary',
        ]);

        $base = [
            'id' => $loan->id,
            'application_number' => $loan->application_number,
            'member_name' => $loan->groupMember->user->name,
            'circle' => $loan->circle,
            'amount' => $loan->amount,
            'duration_weeks' => $loan->duration_weeks,
            'interest_rate' => $loan->interest_rate,
            'total_repayable' => $loan->total_repayable,
            'weekly_installment' => $loan->weekly_installment,
            'outstanding_balance' => $loan->outstanding_balance,
            'start_date' => $loan->start_date,
            'end_date' => $loan->end_date,
            'status' => $loan->status,
        ];

        if ($isTreasurerRole) {
            $base['total_paid'] = $loan->total_paid;
            $base['mpesa_reference'] = $loan->mpesa_reference;
            $base['mpesa_sent_at'] = $loan->mpesa_sent_at;
            $base['rejection_reason'] = $loan->rejection_reason;

            if ($loan->relationLoaded('approvals')) {
                $approvals = $loan->approvals;
                $approvedCount = $approvals->where('status','approved')->count();
                $rejectedCount = $approvals->where('status','rejected')->count();
                $pendingCount = $approvals->where('status','pending')->count();

                $base['approval_status'] = [
                    'total_approvers' => $approvals->count(),
                    'approved' => $approvedCount,
                    'rejected' => $rejectedCount,
                    'pending' => $pendingCount,
                    'fully_approved' => $rejectedCount === 0 && $pendingCount === 0,
                    'approvers' => $approvals->map(fn($a) => [
                        'approver' => $a->approver->name,
                        'role' => $a->approver_role,
                        'status' => $a->status,
                        'notes' => $a->notes,
                        'acted_at' => $a->acted_at,
                    ]),
                ];
            }
        }
        return $base;
    }
}

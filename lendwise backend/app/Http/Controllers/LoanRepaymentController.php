<?php

namespace App\Http\Controllers;

use App\Http\Requests\LoanRepayment\RecordRepaymentRequest;
use App\Models\Arrear;
use App\Models\Group;
use App\Models\Loan;
use App\Models\LoanPaymentAdvice;
use App\Models\LoanRepayment;
use App\Models\Meeting;
use App\Models\Notification;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class LoanRepaymentController extends Controller
{
    public function index(Request $request,Group $group,Loan $loan): JsonResponse
    {
        $this->validateLoanBelongsToGroup($loan,$group);
        $user = $request->user();

        if ($user->role->value === 'member') {
            $member = $group->members()->where('user_id', $user->id)->first();
            if ($loan->group_member_id !== $member?->id) {
                return response()->json([
                    'message' => 'You can only view your own loan repayment.',
                ],403);
            }
        }
        $repayments = $loan->repayments()
             ->with([
                'meeting:id,meeting_date,meeting_number',
                'recorder:id,name',
             ])
             ->orderBy('week_number')
             ->get()
             ->map(fn($r) => [
                'id' => $r->id,
                'week_number' => $r->week_number,
                'meeting_date' => $r->meeting->meeting_date,
                'meeting_number' => $r->meeting_number,
                'amount_paid' => $r->amount_paid,
                'payment_type' => $r->payment_type,
                'notes' => $r->notes,
                'recorded_by' => $r->recorder->name,
                'recorded_at' => $r->created_at,
             ]);

         $advice = $loan->paymentAdvice()
            ->orderBy('week_number')
            ->get()
            ->map(fn ($a) => [
                'week_number' => $a->week_number,
                'due_date' => $a->due_date,
                'amount_due' => $a->amount_due,
                'amount_paid' => $a->amount_paid,
                'shortfall' => $a->shortfall,
                'status' => $a->status,
                'paid_at' => $a->paid_at,
            ]);
        return response()->json([
            'loan' => [
                'application_number' => $loan->application_number,
                'member_name' => $loan->groupMember->user->name,
                'circle' => $loan->circle,
                'amount' => $loan->amount,
                'total_repayable' => $loan->total_repayable,
                'weekly_installment' => $loan->weekly_installment,
                'total_paid' => $loan->total_paid,
                'outstanding_balance' => $loan->outstanding_balance,
                'start_date' => $loan->start_date,
                'end_date' => $loan->end_date,
                'status' => $loan->status,
                'duration_weeks' => $loan->duration_weeks,
            ],
            'payment_schedule' => $advice,
            'repayment_history' => $repayments,
            'summary' => [
                'weeks_paid' => $repayments->count(),
                'weeks_remaining' => $loan->duration_weeks - $repayments->count(),
                'total_paid' => $loan->total_paid,
                'outstanding' => $loan->outstanding_balance,
                'on_track' => $loan->outstanding_balance > 0 && !$advice->where('status', 'arrears')->count(),
            ],
        ], 200);        
    }

    public function store(RecordRepaymentRequest $request,Group $group,Meeting $meeting): JsonResponse
    {
        if ($meeting->group_id !== $group->id) {
            return response()->json([
                'message' => 'Meeting does not belong to this group.',
            ],404);
        }

        if ($meeting->status !== 'in_progress') {
            return response()->json([
                'message' => 'Repayments can only be recorded during  an in-progress meeting.',
            ],422);
        }

        $loan = Loan::findOrFail($request->loan_id);

        $this->validateLoanBelongsToGroup($loan,$group);

        if ($loan->status !== 'active') {
            return response()->json([
                'message' => "Cannot record repayment. Loan status is:{$loan->status}.",
            ],422);
        }

        $currentAdvice = LoanPaymentAdvice::where('loan_id', $loan->id)
              ->whereIn('status', ['pending','arrears'])
              ->orderBy('week_number')
              ->first();

            if (!$currentAdvice) {
                return response()->json([
                    'message' => 'No outstanding payment found for this loan. '
                        . 'The loan may already be fully paid.',
                ],422);
            }  

            $expectedAmount = $currentAdvice->amount_due;
            $amountPaid = $request->amount_paid;

            if ($amountPaid != $expectedAmount) {
                return response()->json([
                    'message' => "Incorrect repayment amount. "
                        . "Expected: KES " . number_format($expectedAmount) . "."
                        . "Provided: KES " . number_format($amountPaid) . "."
                        . "Repayment must be thr exact weekly installment amount.",
                    'expected_amount' => $expectedAmount,
                    'provided_amount' => $amountPaid,    
                ],422);
            }

            return DB::transaction(function () use ($request,$group,$meeting,$loan,$currentAdvice,$amountPaid) {
                $repayment = LoanRepayment::create([
                    'loan_id' => $loan->id,
                    'meeting_id' => $meeting->id,
                    'loan_payment_advice_id' => $currentAdvice->id,
                    'amount_paid' => $amountPaid,
                    'week_number' => $currentAdvice->week_number,
                    'payment_type' => $request->payment_type,
                    'recorded_by' => $request->user()->id,
                    'notes' => $request->notes,
                ]);

                $currentAdvice->update([
                    'amount_paid' =>$amountPaid,
                    'status' => 'paid',
                    'paid_at_meeting_id' => $meeting->id,
                    'paid_at' => now(),
                    'shortfall' =>0.00,
                ]);

                $newTotalPaid = $loan->total_paid + $amountPaid;
                $newOutstanding = $loan->outstanding_balance - $amountPaid;

                $meeting->increment('total_repayments_collected', $amountPaid);

                $arrearsCleared = false;

                if ($currentAdvice->wasRecentlyCreated === false) {
                    $arrear = Arrear::where('loan_payment_advice_id', $currentAdvice)
                       ->where('status', 'open')
                       ->first();
                    
                    if ($arrear) {
                        $arrear->update([
                            'amount_recovered' =>$amountPaid,
                            'outstanding' => 0.00,
                            'recovery_method' => $this->mapPaymentTypeToRecovery($request->payment_type),
                            'status' => 'cleared',
                            'cleared_at' => now(),
                        ]);

                        $openArrears = Arrear::where('group_id', $group->id)
                             ->where('status','open')
                             ->count();

                        if ($openArrears === 0) {
                            $group->update([
                                'has_arrears' => false,
                                'status' =>'active',
                            ]);
                            $arrearsCleared = true;

                            $this->notifyGroupUnsuspended($group,$loan);
                        }     
                    }   
                }

                $loanCompleted = false;
                $circleUpgraded = false;

                if ($newOutstanding <= 0) {
                    $loan->update([
                        'status' => 'completed',
                        'total_paid' => $newTotalPaid,
                        'outstanding_balance' => 0.00,
                    ]);

                    $loanCompleted = true;

                    $member = $loan->groupMember;
                    $circleUpgraded = $this->checkCircleProgression($loan,$member,$group);

                    $this->notifyLoanCompleted($loan,$group);
                } else {
                    $loan->update([
                        'total_paid' => $newTotalPaid,
                        'outstanding_balance' => $newOutstanding,
                    ]);
                }

                $nextAdvice = LoanPaymentAdvice::where('loan_id', $loan->id)
                     ->where('status','pending')
                     ->orderBy('week_number')
                     ->first();

                if ($nextAdvice) {
                    $this->notifyNextRepaymentDue($loan,$nextAdvice);
                }  
                
                return response()->json([
                    'message' => 'Repayment recorded successfully.',
                    'repayment' => [
                        'week_number' => $repayment->week_number,
                        'amount_paid' => $amountPaid,
                        'payment_type' => $request->payment_type,
                        'meeting_date' => $meeting->meeting_date,
                    ],
                    'loan_status' => [
                        'total_paid' => $newTotalPaid,
                        'outstanding_balance' => max(0, $newOutstanding),
                        'status' => $loan->fresh()->status,
                        'loan_completed' => $loanCompleted,
                        'circle_upgraded' => $circleUpgraded,
                    ],
                    'group_status' => [
                        'has_arrears' => $group->fresh()->has_arrears,
                        'arrears_cleared' => $arrearsCleared,
                        'group_status' => $group->fresh()->status,
                    ],
                    'next_payment' => $nextAdvice ? [
                        'week_number' => $nextAdvice->week_number,
                        'due_date' => $nextAdvice->due_date,
                        'amount_due' => $nextAdvice->amount_due,
                    ] : null
                ], 201);
            });
    }

    public function groupRepaymentSummary(Request $request,Group $group):JsonResponse
    {
        $user = $request->user();

        if (!in_array($user->role->value, ['admin','loan_officer','chairperson','treasurer','secretary',]))
            {
                return response()->json([
                    'message' => 'You do not have permission to view this summary.',
                ],403);
            }

            $activeMembers = $group->members()
                ->where('status','active')
                ->with([
                    'user:id,name',
                    'loans' => fn($q) => $q->whereIn('status', ['active','completed'])
                        ->with(['paymentAdvice','repayments']),
                ])
                ->get();

            $summary = $activeMembers->map(function ($member) {
                $activeLoan = $member->loans
                     ->firstWhere('status','active');

                $completedLoans = $member->loans
                    ->where('status','completed');
                    
                return [
                    'member_name' => $member->user->name,
                    'group_role' => $member->group_role,
                    'total_savings' => $member->total_savings,
                    'active_loan' => $activeLoan ? [
                        'application_number' => $activeLoan->application_number,
                        'circle'             => $activeLoan->circle,
                        'amount'             => $activeLoan->amount,
                        'total_repayable'    => $activeLoan->total_repayable,
                        'total_paid'         => $activeLoan->total_paid,
                        'outstanding'        => $activeLoan->outstanding_balance,
                        'weeks_paid'         => $activeLoan->paymentAdvice
                             ->where('status','paid')->count(),
                        'weeks_remaining'   => $activeLoan->paymentAdvice
                             ->whereIn('status', ['pending','arrears'])->count(),
                        'has_arrears'       => $activeLoan->paymentAdvice
                             ->where('status','arrears')->count() > 0,
                        'next_due'         => $activeLoan->paymentAdvice
                             ->whereIn('status', ['pending','arrears'])
                             ->sortBy('week_number')
                             ->first() ?->due_date,               
                    ] : null,
                    'completed_loans'   => $completedLoans->count(),
                    'total_ever_borrowed' => $completedLoans->sum('amount')
                          + ($activeLoan?->amount ?? 0),
                    'total_ever_repaid'   => $completedLoans->sum('total_repayable')
                          + ($activeLoan?->total_paid ?? 0),     
                ];    
            });
            
            $allActiveLoans = $activeMembers->pluck('loans')
                  ->flatten()
                  ->where('status','active');
                 
            return response()->json([
                'group'  => $group->only('id','name','circle_level','has_arrears'),
                'members'=> $summary,
                'group_totals' => [
                    'total_outstanding'  => $allActiveLoans->sum('outstanding_balance'),
                    'total_disbursed'  => $allActiveLoans->sum('amount'),
                    'total_collected'  => $allActiveLoans->sum('total_paid'),
                    'members_with_arrears'  => $allActiveLoans->filter(
                        fn($l)   => $l->paymentAdvice->where('status','arrears')->count() > 0
                    )->count(),
                ],
            ],200);      
    }

    public function meetingRepayments(Request $request,Group $group,Meeting $meeting): JsonResponse
    {
        if ($meeting->group_id !== $group->id) {
            return response()->json([
                'message' => 'Meeting does not belong to this group.',
            ],404);
        }

        $repayments = LoanRepayment::where('meeting_id', $meeting->id)
             ->with([
                'loan.groupMember.user',
                'recorder:id,name',
             ])
             ->get()
             ->map(fn($r) => [
                'member_name'  => $r->loan->groupMember->user->name,
                'application_number' => $r->loan->application_number,
                'circle'             => $r->loan->circle,
                'week_number'        => $r->week_number,
                'amount_paid'        => $r->amount_paid,
                'payment_type'       => $r->payment_type,
                'outstanding_after'  => $r->loan->outstanding_balance,
                'notes'              => $r->notes,
                'recorded_by'        => $r->recorder->name,
             ]);

        return response()->json([
            'meeting' => [
                'id'  => $meeting->id,
                'meeting_number'  => $meeting->meeting_number,
                'meeting_date'    => $meeting->meeting_datec,      
            ],
            'repayments'  => $repayments,
            'total_collected' => $repayments->sum('amount_paid'),
            'total_repayments' => $repayments->count(),
        ],200);     
    }

    private function checkCircleProgression(Loan $loan,$member,Group $group): bool 
    {
        if ($loan->circle !== 1) return false;

        if ($member->current_circle !== 1) return false;

        $hasArrears = Arrear::where('group_id', $group->id)
           ->whereHas('loan', fn($q) => $q->where('group_member_id', $member->id))
           ->where('status','open')
           ->exists();

        if ($hasArrears) return false;
        
        $memberCount = $group->members()
             ->where('status','active')
             ->count();

        if ($memberCount < 6) return false;
        
        if ($member->total_savings < 600) return false;

        $member->update(['current_circle' => 2]);

        Notification::create([
            'user_id'  => $member->user_id,
            'type'     => 'general',
            'channel'  => 'both',
            'recipient_phone' => $member->user->mpesa_number,
            'recipient_email' => $member->user->email,
            'message'         => "Congratulations {$member->user->name} ! "
                 . "You have successfully completed ChapChap Circle 1 "
                 . "and are now eligible for Circle 2 loans of up to KES 10,000. "
                 . "Speak to your Loan Officer at your next meeting to apply.",
            'notifiable_type' => Loan::class,
            'notifiable_id'   => $loan->id,
            'status'          => 'pending', 
        ]);

        return true;
    }

    private function mapPaymentTypeToRecovery(string $paymentType): string
    {
        return match ($paymentType) {
            'self'       => 'self',
            'group'      => 'group_cover',
            'collateral' => 'collateral',
            default      => 'pending',
        };
    }

    private function notifyGroupUnsuspended(Group $group,Loan $loan): void
    {
        $loanOfficer = $group->loanOfficer;

        Notification::create([
            'user_id'         => $loanOfficer->user_id,
            'type'            => 'arrears_cleared',
            'channel'         => 'both',
            'recipient_phone' => $loanOfficer->user->phone,
            'recipient_email' => $loanOfficer->user->email,
            'message'         => "All arrears for group {$group->name} have been cleared. "
                . "The group has been reactivated and loan disbursements can resume.",
            'notifiable_type' => Group::class,
            'notifiable_id'   => $group->id,
            'status'          => 'pending',
        ]);
    }

    private function notifyLoanCompleted(Loan $loan,Group $group): void 
    {
        $member = $loan->groupMember;

        Notification::create([
            'user_id'    => $member->user_id,
            'type'       => 'repayment_received',
            'channel'    => 'both',
            'recipient_phone' => $member->user->mpesa_number,
            'recipient_email' => $member->user->email,
            'message'         => "Congratulations {$member->user->name}! "
                . "Your loan {$loan->application_number} of KES "
                . number_format($loan->amount)
                . " has been fully repaid. "
                . "Total paid: KES " . number_format($loan->total_repayable) . "."
                . "You are now eligible to apply for a new loan at your next meeting.",
            'notifiable_type' => Loan::class,
            'notifiable_id'   => $loan->id,
            'status'          => 'pending', 
        ]);
    }

    private function notifyNextRepaymentDue(Loan $loan, LoanPaymentAdvice $nextAdvice): void 
    {
        $member = $loan->groupMember;

        Notification::create([
            'user_id'   => $member->user_id,
            'type'      => 'repayment_due',
            'channel'   => 'both',
            'recipient_phone' => $member->user->mpesa_number,
            'recipient_email' => $member->user->email,
            'message'         => "Dear {$member->user->name}, your next loan repayment "
                . "of KES " . number_format($nextAdvice->amount_due)
                . " (Week {$nextAdvice->week_number}) is due on {$nextAdvice->due_date}. "
                . "Please ensure you attend your group meeting on that date.",
            'notifiable_type'  => Loan::class,
            'notifiable_id'    => $loan->id,
            'status'           => 'pending',    
        ]);
    }

    private function validateLoanBelongsToGroup(Loan $loan, Group $group): void 
    {
        if ($loan->groupMember->group_id !== $group->id) {
            abort(response()->json([
                'message' => 'Loan does not belong to this group.',
            ],404));
        }
    }
}

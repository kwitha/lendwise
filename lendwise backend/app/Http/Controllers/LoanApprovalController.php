<?php

namespace App\Http\Controllers;

use App\Http\Requests\LoanApproval\ActOnLoanRequest;
use App\Models\Group;
use App\Models\Loan;
use App\Models\LoanApproval;
use App\Models\Notification;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
class LoanApprovalController extends Controller
{
    public function index(Request $request,Group $group,Loan $loan): JsonResponse
    {
        $this->validateLoanBelongsToGroup($loan,$group);

        $user = $request->user();
        $approvals = $loan->approvals()->with('approver:id,name,role')->get();
        $approvedCount = $approvals->where('status','approved')->count();
        $rejectedCount = $approvals->where('status','rejected')->count();
        $pendingCount = $approvals->where('status','pending')->count();
        $totalCount = $approvals->count();
        $myApproval = $approvals->firstWhere('approver_id', $user->id);
        $myUndoAvailabel = $myApproval && $myApproval->status === 'rejected' && $myApproval->undo_deadline && now()->lessThan($myApproval->undo_deadline);
        $isTreasurerRole = in_array($user->role->value, ['admin','loan_officer','chairperson','treasurer','secretary',]);
        $response = [
            'loan' => [
                'id' => $loan->id,
                'application_number' => $loan->application_number,
                'member_name' => $loan->groupMember->user->name,
                'amount' => $loan->amount,
                'status' => $loan->status,
            ],
            'approval_summary' => [
                'total_approvers' => $totalCount,
                'approved' => $approvedCount,
                'rejected' => $rejectedCount,
                'pending' => $pendingCount,
                'fully_approved' => $rejectedCount === 0 && $pendingCount === 0,
                'is_blocked' => $rejectedCount > 0,
            ],
            'my_approval' => $myApproval ? [
                'status' => $myApproval->status,
                'notes' => $myApproval->notes,
                'acted_at' => $myApproval->acted_at,
                'undo_available' => $myUndoAvailabel,
                'undo_deadline' => $myApproval->undo_deadline,
                'was_undone' => $myApproval->was_undone,
            ] : null,
        ];

        if ($isTreasurerRole) {
            $response['approvers'] = $approvals->map(fn($a) => [
                'approver_name' => $a->approver->name,
                'approver_role' => $a->approver_role,
                'status' => $a->status,
                'notes' => $a->notes,
                'acted_at' => $a->acted_at,
                'undo_available' => $a->status === 'rejected' && $a->undo_deadline && now()->lessThan($a->undo_deadline),
                'undo_deadline' => $a->undo_deadline,
                'was_undone' => $a->was_undone,
            ]);
        }

        return response()->json($response, 200);
    }

    public function act(ActOnLoanRequest $request,Group $group,Loan $loan): JsonResponse
    {
        $this->validateLoanBelongsToGroup($loan,$group);
        $user = $request->user();
        $action = $request->action;
        $approval = LoanApproval::where('loan_id', $loan->id)
             ->where('approver_id', $user->id)
             ->first();

        if (!$approval) {
            return response()->json([
                'message' => 'You do not have an approval action required for this loan.',
            ], 403);
        }
        
        return match ($action) {
            'approved' => $this->handleApproval($request, $loan, $approval, $user, $group),
            'rejected' => $this->handleApproval($request, $loan, $approval, $user, $group),
            'undo' => $this->handleUndo($loan, $approval, $user),
            'change_vote' => $this->handleChangeVote($request, $loan, $approval, $user, $group),
        };
 }
    public function myPendingApprovals(Request $request): JsonResponse
    {
        $user = $request->user();
        $pendingApprovals = LoanApproval::where('approver_id', $user->id)
            ->where('status','pending')
            ->with([
                'loan' =>fn($q) => $q->with([
                    'groupMember.user',
                    'groupMember.group:id,name',
                ]),
            ])
            ->get()
            ->filter(fn($a) => $a->loan && $a->loan->status === 'pending')
            ->map(fn($a) => [
                'loan_id' => $a->loan->id,
                'application_number' => $a->loan->application_number,
                'member_name' => $a->loan->groupMember->user->name,
                'group_name' => $a->loan->groupMember->group->name,
                'circle' => $a->loan->circle,
                'amount' => $a->loan->amount,
                'total_repayable' => $a->loan->total_repayable,
                'weekly_installment' => $a->loan->weekly_installment,
                'duration_weeks' => $a->loan->duration_weeks,
                'interest_rate' => $a->loan->interest_rate,
                'my_role' => $a->approver_role,
                'applied_at' => $a->loan->created_at,
                'approve_url' => "/api/groups/{$a->loan->groupMember->group->id}"
                    . "/loans/{$a->loan->id}/approve",
            ]);

            return response()->json([
                'message' => $pendingApprovals->isEmpty()
                    ? 'You have no pending loan approvals.'
                    : "You have {$pendingApprovals->count()} pending loan approval(s).",
                'pending_approvals' => $pendingApprovals->values(),
                'total' => $pendingApprovals->count(),    
            ],200);
    }

    public function allPendingApprovals(): JsonResponse
    {
        $loans = Loan::where('status','pending')
           ->with([
            'groupMember.user',
            'groupMember.group:id,name',
            'approvals.approver:id,name,role',
           ])
           ->latest()
           ->get()
           ->map(function ($loan) {
                 $approvals = $loan->approvals;
                 $pendingCount = $approvals->where('status', 'pending')->whereNotIn('approver_role',['admin'])->count();
                 $approvedCount = $approvals->where('status','approved')->count();
                 $rejectedCount = $approvals->where('status','rejected')->count();

                 return [
                    'loan_id' => $loan->id,
                    'application_number' => $loan->application_number,
                    'member_name' => $loan->groupMember->user->name,
                    'group_name' => $loan->groupMember->group->name,
                    'circle' => $loan->circle,
                    'amount' => $loan->amount,
                    'applied_at' => $loan->created_at,
                    'approval_progress' => [
                        'total' => $approvals->count(),
                        'approved' =>$approvals,
                        'rejected' => $rejectedCount,
                        'pending' => $pendingCount,
                    ],
                    'rejected_by' => $approvals
                        ->where('status','rejected')
                        ->map(fn($a) => [
                            'name' => $a->approver->name,
                            'role' => $a->approver_role,
                            'reason' => $a->notes,
                            'undo_deadline' => $a->undo_deadline,
                            'can_undo' => $a->undo_deadline && now()->lessThan($a->undo_deadline),
                        ])->values(),
                        'pending_approvers' => $approvals
                               ->where('status', 'pending')
                               ->whereNotIn('approver_role', ['admin'])
                               ->map(fn($a) => [
                                'name' => $a->approver->name,
                                'role' => $a->approver_role,
                               ])->values(),
                 ];
           });

           return response()->json([
            'pending_loans' => $loans,
            'total' => $loans->count(),
           ],200);
    }

    private function handleApproval(ActOnLoanRequest $request,Loan $loan,LoanApproval $approval,User $user,Group $group):JsonResponse
    {
        if (!in_array($loan->status, ['pending','rejected'])) {
            return response()->json([
                'message' => "This loan cannot be approved.Current status: {$loan->status}.",
            ],422);
        }

        if ($approval->status === 'approved') {
            return response()->json([
                'message' => 'You have already approved this loan.',
            ],422);
        }

        if ($user->role->value === 'loan_officer') {
            $membersPending = $loan->approvals()
                ->whereNotIn('approver_role', ['loan_officer', 'admin'])
                ->where('status','pending')
                ->exists();

                if ($membersPending) {
                    return response()->json([
                        'message' => 'Loan officer approvals is not yet allowed. '
                               . 'All group members must approve first.',
                    ],422);
                }
        }
            return DB::transaction(function () use ($loan,$approval,$group) {
                $approval->update([
                    'status' => 'approved',
                    'notes' => null,
                    'acted_at' => now(),
                ]);

                $remainingRejections = $loan->approvals()
                       ->where('status', 'rejected')
                       ->whereNotIn('approver_role', ['admin'])
                       ->count();

                $remainingPending = $loan->approvals()
                      ->where('status', 'pending')
                      ->whereNotIn('approver_role', ['admin'])
                      ->count();
                      
                if ($remainingRejections === 0 && $remainingPending === 0) {
                    $loan->approvals()
                        ->where('approver_role', 'admin')
                        ->update(['status' => 'approved', 'acted_at' => now()]);

                    $loan->update(['status' => 'approved']);
                    $this->notifyAdminLoanReady($loan,$group);
                    $this->notifyMemberLoanApproved($loan);  
                    
                    return response()->json([
                        'message' => 'Loan fully approved. '
                            . 'Admin can now disburse within 24 hours of meeting close.',
                        'loan_status' => 'approved',    
                    ],200);
                }  
                
                $pendingApprovers = $loan->approvals()
                    ->with('approver:id,name')
                    ->where('status','pending')
                    ->whereNotIn('approver_role', ['admin'])
                    ->get()
                    ->map(fn($a) => [
                        'name' => $a->approver->name,
                        'role' => $a->approver_role,
                    ]);

                return response()->json([
                    'message' => 'Your approval has been recorded. '
                          . 'Waiting for remaining approvals.',
                    'loan_status' => $loan->status,
                    'your_action' => 'approved',
                    'pending_approvers' => $pendingApprovers,
                    'pending_count' => $pendingApprovers->count(),      
                ],200);    
            });
    }

            private function handleRejection(ActOnLoanRequest $request,Loan $loan,LoanApproval $approval,User $user,Group $group):JsonResponse
            {
                if ($loan->status === 'rejected') {
                    return response()->json([
                        'message' => 'This loan has already been rejected.',
                    ],422);
                }

                if (!in_array($loan->status, ['pending'])) {
                    return response()->json([
                        'message' => "Cannot reject a loan with status: {$loan->status}.",
                    ],422);
                }

                if ($approval->status === 'rejected') {
                    return response()->json([
                        'message' => 'You have already rejected this loan.',
                    ],422);
                }

                return DB::transaction(function () use ($request,$loan,$approval,$user,$group) {
                    $undoDeadline = now()->addMinutes(15);

                    $approval->update([
                        'status' =>'rejected',
                        'notes' => $request->notes,
                        'acted_at' => now(),
                        'rejected_at' => now(),
                        'undo_deadline'=> $undoDeadline,
                    ]);

                    $loan->update([
                        'status' => 'rejected',
                        'rejection_reason' => $request->notes,
                    ]);

                    $this->notifyRejection($loan,$approval,$user,$group);

                    return response()->json([
                        'message' => 'Loan rejected successfully. ',
                        'loan_status' => 'rejected',
                        'rejected_by' => $user->name,
                        'reason' => $request->notes,
                        'undo_window' => [
                            'available' => true,
                            'deadline' => $undoDeadline->toDateTimeString(),
                            'minutes_left' => 15,
                            'message' => 'You can undo this rejection within 15 minutes '
                                 . 'if it was a mistake. After that the issue must be '
                                 . 'discussed and resolved at the next group meeting.',
                        ],
                        'next_step' => 'If intentional,the group must discuss and resolve '
                           . 'the issue at the next meeting before the loan can be reinstated.',
                    ],200);
                });
            }

            private function handleUndo(Loan $loan,LoanApproval $approval,User $user):JsonResponse
            {
                if ($approval->status !== 'rejected') {
                    return response()->json([
                        'message' => 'You can only undo a rejection. '
                             . "Your current status on this loan is: {$approval->status}.",
                    ],422);
                }

                if (!$approval->undo_deadline || now()->greaterThan($approval->undo_deadline)) {
                    $minutesAgo = $approval->rejected_at
                        ? now()->diffInMinutes($approval->rejected_at)
                        : 'unknown';

                    return response()->json([
                        'message' => 'The 15-minute undo window has expired. '
                             . "You rejected this loan {$minutesAgo} minutes ago. "
                             . 'To reinstate this loan, the issue must be discussed '
                             . 'at the next group meeting and you must change your vote.',
                        'rejected_at' => $approval->rejected_at,
                        'undo_deadline' => $approval->undo_deadline,
                        'next_step' => 'Use change_vote action during the next in-progress meeting.',     
                    ],422);    
                }

                return DB::transaction(function () use ($loan,$approval,$user) {
                    $approval->update([
                        'status' => 'pending',
                        'notes' => null,
                        'acted_at' => null,
                        'rejected_at' => null,
                        'undo_deadline' => null,
                        'was_undone' => true,
                    ]);

                    $remainingRejections = $loan->approvals()
                          ->where('status', 'rejected')
                          ->count();

                    if ($remainingRejections === 0) {
                        $loan->update([
                            'status' => 'pending',
                            'rejection_reason' => null,
                        ]);
                    }   
                    return response()->json([
                        'message' => 'Rejection undone successfully. '
                             . 'Your approval is back to pending.',
                        'loan_status' => $loan->fresh()->status,
                        'next_step' => 'Please cast your vote again on this loan.',     
                    ], 200);   
                });
            }

            private function handleChangeVote(ActOnLoanRequest $request,Loan $loan,LoanApproval $approval,User $user,Group $group):JsonResponse
            {
                if ($approval->status !== 'rejected') {
                    return response()->json([
                        'message' => 'You can only change a rejected vote. '
                            . "Your current status on this loan is: {$approval->status}.",
                    ], 422);
                }

                if ($approval->undo_deadline && now()->lessThan($approval->undo_deadline)) {
                    $minutesLeft = now()->diffInMinutes($approval->undo_deadline);
                    return response()->json([
                        'message' => "The undo window is still open ({$minutesLeft} minutes left). "
                        . "Please use the 'undo' action instead of 'change_vote'.",
                    ],422);
                }

                $meeting = Meeting::where('group_id', $group->id)
                    ->where('status', 'in_progress')
                    ->first();

                if (!$meeting) {
                    return response()->json([
                        'message' => 'Vote change is only allowed during an in-progress group meeting. '
                             . 'Please bring this issue  to the next meeting for discussion.',
                    ],422);
                }   
                return DB::transaction(function () use ($loan, $approval, $user, $group) {
                    $approval->update([
                        'status' => 'approved',
                        'notes' => null,
                        'acted_at' => now(),
                        'rejected_at' => null,
                        'undo_deadline' => null,
                    ]);

                    $remainingRejections = $loan->approvals()
                         ->where('status','rejected')
                         ->count();

                    if ($remainingRejections === 0) {
                        $loan->update([
                            'status' => 'pending',
                            'rejection_reason' => null,
                        ]);

                        $remainingPending = $loan->approvals()
                            ->where('status','pending')
                            ->whereNotIn('approver_role',['admin'])
                            ->count();

                        if ($remainingPending === 0) {
                            $loan->approvals()
                               ->where('approver_role','admin')
                               ->update(['status' => 'approved', 'acted_at' => now()]);

                            $loan->update(['status' => 'approved']);
                            $this->notifyAdminLoanReady($loan,$group);
                            $this->notifyMemberLoanApproved($loan);
                            
                            return response()->json([
                                'message' => 'Vote changed to approved. '
                                   . 'All approvals are now complete. '
                                   . 'Admin can disburse within 24 hours of this meeting close.',
                                'loan_status' => 'approved',   
                            ],200);
                        }  
                        $stillPending = $loan->approvals()
                             ->with('approver:id,name')
                             ->where('status','pending')
                             ->whereNotIn('approver_role',['admin'])
                             ->get()
                             ->map(fn($a) => [
                                'name' => $a->approver->name,
                                'role' => $a->approver_role,
                             ]);
                             
                        return response()->json([
                            'message' => 'Your vote has been changed to approved. '
                                 . 'Waiting for remaining approvals.',
                            'loan_status' => 'pending',
                            'pendind_approvers' => $stillPending,     
                        ],200);     
                    }  
                    
                    $otherRejections = $loan->approvals()
                       ->with('approver:id,name')
                       ->where('status','rejected')
                       ->get()
                       ->map(fn($a) => [
                        'name' => $a->approver->name,
                        'role' => $a->approver_role,
                        'reason' => $a->notes,
                       ]);

                    return response()->json([
                        'message' => 'Your vote has been changed to approved. '
                             . 'However other members still have rejections. '
                             . 'All rejections must be resolved before this  loan can proceed.',
                        'loan_status' => 'rejected',
                        'other_rejections' => $otherRejections,     
                    ],200);   
                }); 
            }

            private function notifyRejection(Loan $loan,LoanApproval $approval,User $rejector,Group $group):void {
                $member = $loan->groupMember;
                $loanOfficer = $group->loanOfficer;

                Notification::create([
                    'user_id' => $member->user_id,
                    'type' => 'loan_rejected',
                    'channel' => 'both',
                    'recipient_phone' => $member->user->mpesa_number,
                    'recipient_email' => $member->user->email,
                    'message' => "Dear {$member->user->name}, your loan application "
                        . "{$loan->application_number} of KES " . number_format($loan->amount)
                        . " has been rejected by {$rejector->name}. "
                        . "Reason: {$approval->notes}. "
                        . "The issue will be discussed at the next group meeting.",
                    'notifiable_type' => Loan::class,
                    'notifiable_id' => $loan->id,
                    'status' => 'pending',    
                ]);

                Notification::create([
                    'user_id' => $loanOfficer->user_id,
                    'type' => 'loan_rejected',
                    'channel' => 'both',
                    'recipient_phone' => $loanOfficer->user->phone,
                    'recipient_email' => $loanOfficer->user->email,
                    'message' => "Loan {$loan->application_number} for "
                         . "{$member->user->name} in group {$group->name} "
                         . "has been rejected by {$rejector->name}. "
                         . "Reason: {$approval->notes}. "
                         . "Please facilitate discussion at the next meeting.",
                    'notifiable_type' => Loan::class,
                    'notifiable_id' => $loan->id,
                    'status' => 'pending',      
                ]);
            }

            private function notifyAdminLoanReady(Loan $loan,Group $group):void 
            {
                $admin = User::where('role','admin')->first();
                if (!$admin) return;

                Notification::create([
                    'user_id' => $admin->id,
                    'type' => 'loan_approved',
                    'channel' => 'both',
                    'recipient_phone' => $admin->phone,
                    'recipient_email' => $admin->email,
                    'message' => "Loan {$loan->application_number} for "
                         . "{$loan->groupMember->user->name} in group {$group->name} "
                         . "is fully approved. "
                         . "Amount: KES " . number_format($loan->amount) . "." 
                         . "Please disburse within 24 hours of meeting close.",
                    'notifiable_type' => Loan::class,
                    'notifiable_id' => $loan->id,
                    'status' => 'pending',     
                ]);
            }

            private function notifyMemberLoanApproved(Loan $loan): void 
            {
                $member = $loan->groupMember;

                Notification::create([
                    'user_id' => $member->user_id,
                    'type' => 'loan_approved',
                    'channel' => 'both',
                    'recipient_phone' => $member->user->mpesa_number,
                    'recipient_email' => $member->user->email,
                    'message' => "Dear {$member->user->name}, your loan application "
                         . "{$loan->application_number} of KES " . number_format($loan->amount)
                         . " has been fully approved. "
                         . "Your loan will be disbursed to your M-Pesa "
                         . "{$member->user->mpesa_number} within 24 hours of meeting close. "
                         . "Total repayable: KES " . number_format($loan->total_repayable)
                         . " in {$loan->duration_weeks} weekly installments.",
                    'notifiable_type' => Loan::class,
                    'notifiable_id' => $loan->id,
                    'status' => 'pending',     
                ]);
            }

            private function validateLoanBelongsToGroup(Loan $loan,Group $group): void 
            {
                if ($loan->groupMember->group_id !== $group->id) {
                    abort(response()->json([
                        'message' => 'Loan does not belong to this group.',
                    ],404));
                }
            }
    
    
    
}

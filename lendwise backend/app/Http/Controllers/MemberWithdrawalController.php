<?php

namespace App\Http\Controllers;

use App\Http\Requests\MemberWithdrawal\ApproveWithdrawalRequest;
use App\Http\Requests\MemberWithdrawal\InitiateWithdrawalRequest;
use App\Models\Arrear;
use App\Models\ExpenseShare;
use App\Models\Group;
use App\Models\GroupMember;
use App\Models\Loan;
use App\Models\MemberWithdrawa;;
use App\Models\Notification;
use Illumnate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class MemberWithdrawalController extends Controller
{
    public function index(Request $request,Group $group):JsonResponse
    {
        $withdrawals = MemberWithdrawal::whereHas('groupMember',fn($q) =>
               $q->where('group_id', $group->id))
               ->with([
                'groupMember.user:id,name,email,mpesa_number',
                'initiatedBy:id,name,role',
                'approvedBy:id,name,role',
               ])
               ->latest()
               ->get()
               ->map(fn($w) => $this->formatWithdrawal($w));
        return response()->json([
            'group'       => $group->only('id','name','status'),
            'withdrawals' => $withdrawals,
            'summary'     => [
                'total'     => $withdrawals->count(),
                'initiated' => $withdrawals->where('status','initiated')->count(),
                'on_hold'   => $withdrawals->where('status','on_hold')->count(),
                'approved' => $withdrawals->where('status','approved')->count(),
                'completed' => $withdrawals->where('status','completed')->count(),
                'cancelled' => $withdrawals->where('status','cancelled')->count(),
            ],   
        ],200);       
    }

    public function show(Group $group,MemberWithdrawal $withdrawal):JsonResponse
    {
        $this->validateWithdrawalBelongsToGroup($withdrawal,$group);

        $withdrawal->load([
            'groupMember.user',
            'initiatedBy:id,name,role',
            'approvedBy:id,name,role',
        ]);

        return response()->json([
            'withdrawal' => $this->formatWithdrawal($withdrawal),
        ],200);
    }
    public function initiate(InitiateWithdrawalRequest $request,Group $group,GroupMember $member):JsonResponse
    {
        if ($member->group_id !== $group->id) {
            return response()->json([
                'member'  => 'Member does not belong to this group.',
            ],404);
        }

        if ($member->status !== 'active') {
            return response()->json([
                'message' => 'Only active members can be withdrawn.',
            ],422);
        }

        if (in_array($member->group_role, ['chairperson','treasurer','secretary'])) {
            return response()->json([
                'message'   => "Cannot withdrawa a group leader. "
                     . "Please reassign the {$member->group_role} role to another member first "
                     . "before initiating withdrawal.",
            ],422);
        }

        $existingWithdrawal = MemberWithdrawal::where('group_member_id', $member->id)
              ->whereIn('status', ['initiated', 'on_hold','approved'])
              ->first();

        if ($existingWithdrawal) {
            return response()->json([
                'message'    => 'A withdrawal is already in progress for this member.',
                'withdrawal' => $this->formatWithdrawal($existingWithdrawal), 
            ],422);
        } 
        return DB::transaction(function () use ($request,$group,$member) {
            $activeLoan = Loan::where('group_member_id', $member->id)
                 ->whereIn('status', ['pending','approved','active'])
                 ->first();
            
             $hasActiveLoan = (bool) $activeLoan;
             $guaranteedLoanActive = \App\Models\LoanApproval::where('approver_id', $member->user_id)
                   ->where('status','approved')
                   ->whereHas('loan',fn($q) => $q->whereIn('status',['active','pending','approved']))
                   ->exists();
             $groupHasArrears = $group->has_arrears;
             $totalSavings    = $member->total_savings;
             $outstandingExpenses = ExpensesShare::where('group_member_id', $member->id)
                  ->where('is_paid', false)
                  ->sum('amount');
             $netSavings = max(0,$totalSavings - $outstandingExpenses);
             
             $onHold = $hasActiveLoan || $guaranteedLoanActive || $groupHasArrears;
             $status = $onHold ? 'on_hold' : 'initiated';

             $withdrawal = MemberWithdrawal::create([
                'group_member_id'     => $member->id,
                'initiated_by'        => $request->user()->id,
                'reason'              => $request->reason,
                'has_active_loan'     => $hasActiveLoan,
                'guranteed_loans_cleared' => !$guaranteedLoanActive,
                'group_has_no_arrears'    => !$groupHasArrears,
                'replacement_member_added' => false,
                'total_savings_at_withdrawal' => $totalSavings,
                'expense_shares_deducted'     => $outstandingExpenses,
                'savings_returned'            => $netSavings,
                'status'                      => $status,
             ]);

             $holdReasons = [];
             if ($hasActiveLoan) {
                $holdReasons[] = [
                    'reason'  => 'Member has an active loan.',
                    'detail'  => "Loan {$activeLoan->application_number} of KES "
                        . number_format($activeLoan->amount)
                        . "-Outstanding: KES "
                        . number_format($activeLoan->outstanding_balance) . ".",
                    'action'  => 'Member must fully repay their loan before withdrawal can proceed.',    
                ];
             }

             if ($guaranteedLoanActive)
                $holdReasons[] = [
                     'reason'  => 'Member has guaranteed active loans for other members',
                     'action'  => 'All loans this member has guaranteed must be fully paid.',
                      ];
        

        if ($groupHasArrears) {
            $holdReasons[] = [
                'reason'  => 'Group has outstanding arrears.',
                'action'  => 'All group arrears must be cleared before withdrawal can proceed.',
            ];
        }
        $this->notifyWithdrawalInitiated($withdrawal,$member,$group,$onHold);

        return response()->json([
            'message'   => $onHold
                ? 'Withdrawal initiated but placed on hold. See hold reasons below.'
                : 'Withdrawal initiated successfully. '
                   . 'Awaiting replacement member cofirmation before completion.',
            'withdrawal' => $this->formatWithdrawal($withdrawal->fresh()->load([
                'groupMember.user',
                'initiatedBy:id,name',
            ])),
            'financial_settlement' => [
                'total_savings'  => $totalSavings,
                'expense_shares_deducted' => $outstandingExpenses,
                'net_savings_to_return' => $netSavings,
                'note'                  => 'Savings cannot be used to pay loan balance. '
                    . 'Only outstanding expense share are deducted.', 
            ],
            'hold_reasons'   => $holdReasons,
            'checklist'      => [
                'active_loan_cleared'  => !$hasActiveLoan,
                'guaranteed_loans_cleared' => !$guaranteedLoanActive,
                'group_has_no_arreas'      => !$groupHasArrears,
                'replacement_member_added' => false,  
            ],        
        ],201);
        });   

    }

    public function updateChecklist(Request $request,Group $group,MemberWithdrawal $withdrawal):JsonResponse
    {
        $this->validateWithdrawalBelongsToGroup($withdrawal,$group,);

        if (!in_array($request->user()->role->value, ['admin','loan_officer'])) {
            return response()->json([
                'message'   => 'Only admin or loan officer can update the withdrawal checklist.',
            ],403);
        }

        if (!in_array($withdrawal->status, ['initiated','on_hold'])) {
            return response()->json([
                'message'  => "Cannot update checklist for a withdrawal with status: {$withdrawal->status}.",
            ],422);
        }

        $member = $withdrawal->groupMember;

        return DB::transaction(function () use ($withdrawal,$member,$group) {
            $hasActiveLoan = Loan::where('group_member_id', $member->id)
                 ->whereIn('status', ['pending','approved','active'])
                 ->exists();
            
            $guaranteedLoanActive = \App\Models\LoanApproval::where('approver_id', $member->user_id)
                  ->where('status','approved')
                  ->whereHas('loan',fn($q) => $q->whereIn('status', ['active','pending','approved']))
                  ->exists();
                  
            $groupHasNoArrears = !$group->has_arrears;
            $replacementAdded = $withdrawal->replacement_member_added;
            
            $totalSavings   = $member->total_savings;
            $outstandingExpenses = ExpenseShare::where('group_member_id',$member->id)
                   ->where('is_paid', false)
                   ->sum('amount');
            $netSavings = max(0, $totalSavings - $outstandingExpenses);
            
            $allClear = !$hasActiveLoan
                && !$guaranteedLoanActive && $groupHasNoArrears && $replacementAdded;

            $withdrawal->update([
                'has_active_loan'            => $hasActiveLoan,
                'guaranteed_loan_cleared'    => !$guaranteedLoanActive,
                'group_has_no_arrears'       => $groupHasNoArrears,
                'total_savings_at_withdrawal'=> $totalSavings,
                'expense_shares_deducted'    => $outstandingExpenses,
                'savings_returned'           => $netSavings,
                'status'                     => $allClear ? 'initiated' : 'on_hold',
            ]);
            
            return response()->json([
                'message'   => $allClear
                     ? 'All conditions met. Withdrawal is ready for approval.'
                     : 'Checklist updated. Some conditions are still pending.',
                'withdrawal'  => $this->formatWithdrawal($withdrawal->fresh()->load([
                    'groupMember.user',
                    'initiatedBy:id,name',
                ])),
                'checklist'  => [
                    'active_loan_cleared'       => !$hasActiveLoan,
                    'guaranteed_loans_cleared'  => !$guaranteedLoanActive,
                    'group_has_no_arrears'      => $groupHasNoArrears,
                    'replacement_member_added'  => $replacementAdded, 
                ],
                'ready_for_approval'  => $allClear,    
            ],200);
        });
    }

    public function confirmReplacement(Request $request,Group $group,MemberWithdrawal $withdrawal):JsonResponse
    {
        $this->validateWithdrawalBelongsToGroup($withdrawal,$group);

        if (!in_array($request->user()->role->value,['admin','loan_officer'])) {
            return response()->json([
                'message'  => 'Only admin or loan officer can confirm replacement member.',
            ],403);
        }

        if (!in_array($withdrawal->status, ['initiated','on_hold'])) {
            return response()->json([
                'message'   => "Cannot update a withdrawal with status: {$withdrawal->status}.",
            ],422);
        }

        $currentActiveMembers = $group->members()
               ->where('status','active')
               ->count();
        $circle     = $group->circle_level;
        $minMembers = $circle == 1 ? 5 : 6;
        
        if ($currentActiveMembers <= $minMembers) {
            return response()->json([
                'message'  => "Cannot confirm replacement. "
                       . "Group currently has {$currentActiveMembers} active members. "
                       . "A replacement member must be registered and active first.",
            ],422);
        }

        $withdrawal->update(['replacement_member_added' => true]);

        return $this->updateChecklist($request,$group,$withdrawal);
    }

    public function approve(ApproveWithdrawalRequest $request,Group $group,MemberWithdrawal $withdrawal):JsonResponse
    {
        $this->validateWithdrawalBelongsToGroup($withdrawal,$group);

        if ($withdrawal->status === 'on_hold') {
            return response()->json([
                'message'  => 'Withdrawal is still on hold. '
                      . 'All conditions must be met before approval.',
                'checklist'  => [
                    'active_loan_cleared'      => !$withdrawal->has_active_loan,
                    'guaranteed_loans_cleared' => $withdrawal->guaranteed_loans_cleared,
                    'group_has_no_arrears'     => $withdrawal->group_has_no_arrears,
                    'replacement_member_added' => $withdrawal->replacement_member_added,
                ],      
            ],422);
        }

        if ($withdrawal->status !== 'initiated') {
            return response()->json([
                'message'  => "Withdrawal cannot be approved. "
                     . "Current status: {$withdrawal->status}.",
            ],422);
        }

        $member = $withdrawal->groupMember;

        $hasActiveLoan = Loan::where('group_member_id', $member->id)
              ->whereIn('status', ['pending','approved','active'])
              ->exists();
        
        if ($hasActiveLoan) {
            return response()->json([
                'message'  => 'Cannot approve. Member still has an active loan.',
            ],422);
        } 
        
        $guaranteedActive = \App\Models\LoanApproval::where('approver_id',$member->user_id)
              ->where('status','approved')
              ->whereHas('loan', fn($q) => $q->whereIn('status', ['active','pending','approved']))
              ->exists();

        if ($guaranteedActive) {
            return response()->json([
                'message'   => 'Cannot approve. Member has guaranteed loans that are still active.',
            ],422);
        }
        
        if ($group->has_arrears) {
            return response()->json([
                'message'  => 'Cannot approve. Group still has outstanding arrears.',
            ],422);
        }

        if (!$withdrawal->replacement_member_added) {
            return response()->json([
                'message' => 'Cannot approve. Replacement member has not been confirmed yet.',
            ],422);
        }

        return DB::transaction(function () use ($request,$withdrawal,$member,$group) {
            $totalSavings   = $member->total_savings;
            $outstandingExpenses = ExpenseShare::where('group_member_id',$member->id)
                ->where('is_paid',false)
                ->sum('amount');
            $netSavings = max(0,$totalSavings - $outstandingExpenses);
            
            if ($outstandingExpenses > 0) {
                ExpenseShare::where('group_member_id', $member->id)
                     ->where('is_paid', false)
                     ->update([
                        'is_paid'     => true,
                        'amount_paid' => DB::raw('amount'),
                        'paid_at'     => now(),
                     ]);
            }

            $withdrawal->update([
                'total_savings_at_withdrawal'  => $totalSavings,
                'expense_shares_deducted'      => $outstandingExpenses,
                'savings_returned'             => $netSavings,
                'status'                       => 'completed',
                'approved_by'                  => $request->user()->id,
                'approved_at'                  => now(),
                'completed_at'                 => now(),
                'mpesa_reference'              => $request->mpesa_reference,
            ]);

            $member->update([
                'status'             => 'withdrawn',
                'left_at'            => today(),
                'withdrawal_reason'  => $withdrawal->reason,
                'total_savings'      => 0.00,
            ]);

            $member->user->update(['is_active'  => false]);

            $this->notifyWithdrawalCompleted($withdrawal,$member,$group,$netSavings);

            return response()->json([
                'message'    => 'Member withdrawal completed successfully.',
                'withdrawal' => $this->formatWithdrawal($withdrawal->fresh()->load([
                    'groupMember.user',
                    'initiatedBy:id,name',
                    'approvedBy:id,name',
                ])),
                'settlement'   => [
                    'total_savings'           => $totalSavings,
                    'expense_shares_deducted' => $outstandingExpenses,
                    'net_savings_returned'    => $netSavings,
                    'mpesa_reference'         => $request->mpesa_reference,
                    'disbursed_to'            => $member->user->mpesa_number,  
                ],
                'member_status'    => 'withdrawn',  
            ],200);
        });
    }

    public function cancel(Request $request,Group $group,MemberWithdrawal $withdrawal):JsonResponse
    {
        $this->validateWithdrawalBelongsToGroup($withdrawal,$group);


        if (!in_array($request->user()->role->value, ['admin','loan_officer'])) {
            return response()->json([
                'message'  => 'Only admin or loan officer can  cancel a withdrawal.',
            ],403);
        }

        if (!in_array($withdrawal->status, ['initiated','on_hold'])) {
            return response()->json([
                'message'  => "Cannot cancel a withdrawal with status: {$withdrawal->status}.",
            ],422);
        }

        $withdrawal->update(['status' => 'cancelled']);

        Notification::create([
            'user_id'         => $withdrawal->groupMember->user_id,
            'type'            => 'general',
            'channel'         => 'both',
            'recipient_phone' => $withdrawal->groupMember->user->mpesa_number,
            'recipient_email' => $withdrawal->groupMember->user->email,
            'message'         => "Dear {$withdrawal->groupMember->user->name}, "
                . "your withdrawal request from group {$group->name} has been cancelled. "
                . "please speak to your Loan Officer for more information.",
            'notifiable_type' => MemberWithdrawal::class,
            'notifiable_id'   => $withdrawal->id,
            'status'          => 'pending',    
        ]);

        return response()->json([
            'message'     => 'Withdrawal cancelled successfully.',
            'withdrawal'  => $this->formatWithdrawa($withdrawal->fresh()),  
        ],200);
    }

    private function formatWithdrawal(MemberWithdrawal $withdrawal): array 
    {
        return [
            'id'          => $withdrawal->id,
            'member_name' => $withdrawal->groupMember->user->name,
            'member_mpesa' => $withdrawal->groupMember->user->mpesa_number,
            'group_role'   => $withdrawal->groupMember->group_role,
            'reason'       => $withdrawal->reason,
            'status'       => $withdrawal->status,
            'initiated_by' => $withdrawal->initiatedBy->name,
            'approved_by'  => $withdrawal->approvedBy?->name,
            'checklist'    => [
                'active_loan_cleared'  => !$withdrawal->has_active_loan,
                'guaranteed_loans_cleared'  => $withdrawal->guaranteed_loans_cleared,
                'group_has_no_arrears'      => $withdrawal->group_has_no_arrears,
                'replacement_member_added'  => $withdrawal->replacement_member_added,
            ],
            'financial_settlemet'         => [
                'total_savings'           => $withdrawal->total_savings_at_withdrawal,
                'expense_shares_deducted' => $withdrawal->expense_shares_deducted,
                'net_savings_to_return'   => $withdrawal->savings_returned,
            ],
            'mpesa_reference'     => $withdrawal->mpesa_reference,
            'approved_at'         => $withdrawal->approved_at,
            'completed_at'        => $withdrawal->completed_at,
            'created_at'          => $withdrawal->created_at,           
        ];
    }

    private function validateWithdrawalBelongsToGroup(MemberWithdrawal $withdrawal,Group $group): void    
    {
        if ($withdrawal->groupMember->group_id !== $group->id) {
            abort(response()->json([
                'message'  => 'Withdrawal does not belong to this group.',
            ],404));
        }
    }

    private function notifyWithdrawalInitiated(MemberWithdrawal $withdrawal,GroupMember $member,Group $group,bool $onHold): void 
    {
        Notification::create([
            'user_id'         => $member->user_id,
            'type'            => 'withdrawal_approved',
            'channel'         => 'both',
            'recipient_phone' => $member->user->mpesa_number,
            'recipient_email' => $member->user->email,
            'message'         => $onHold
                ? "Dear {$member->user->name}, your withdrawal request from group "
                    . "{$group->name} has been initiated but is on hold. "
                    . "Please resolve all pending conditions to proceed."
                : "Dear {$member->user->name}, your withdrawal request from group "
                     . "{$group->name} has been initiated. "
                     . "You will be notified once it is completed.",
            'notifiable_type'  => MemberWithdrawal::class,
            'notifiable_id'    => $withdrawal->id,
            'status'           => 'pending',  
        ]);
    }

    private function notifyWithdrawalCompleted(MemberWithdrawal $withdrawal,GroupMember $member,Group $group,float $netSavings): void 
    {
        Notification::create([
            'user_id'         => $member->user_id,
            'type'            => 'withdrawal_completed',
            'channel'         => 'both',
            'recipient_phone' => $member->user->mpesa_number,
            'recipient_email' => $member->user->email,
            'message'         => "Dear {$member->user->name}, your withdrawal from group "
                . "{$group->name} has been completed. "
                . "KES " . number_format($netSavings)
                . " has been sent to your M-Pesa {$member->user->mpesa_number}. "
                . "Thank you for being part of LendWise. "
                . "We wish you all the best in your business.",
            'notifiable_type' => MemberWithdrawal::class,
            'notifiable_id'   => $withdrawal->id,
            'status'          => 'pending',     
        ]);
    }    
}

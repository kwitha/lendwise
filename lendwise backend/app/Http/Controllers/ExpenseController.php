<?php

namespace App\Http\Controllers;

use App\Http\Requests\Expense\MarkExpenseSharePaidRequest;
use App\Http\Requests\Expense\StoreExpenseRequest;
use App\Http\Requests\Expense\UpdateExpenseRequest;
use App\Models\Expense;
use App\Models\ExpenseShare;
use App\Models\Group;
use App\Models\Meeting;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class ExpenseController extends Controller
{
    public function index(Group $group, Meeting $meeting):JsonResponse
    {
        if ($meeting->group_id !== $group->id) {
            return response()->json([
                'message' => 'Meeting does not belong to this group.',
            ],404);
        }

        $expenses = $meeting->expenses()
             ->with(['shares.groupMember.user', 'recorder:id,name'])
             ->get()
             ->map(fn($expense) => $this->formatExpense($expense));

        $totalExpenses = $expenses->sum('total_amount');
        $totalOutstanding = $expenses->sum('outstanding_amount');
        
        return response()->json([
            'meeting' => [
                'id' => $meeting->id,
                'meeting_number' => $meeting->meeting_number,
                'meeting_date' => $meeting->meeting_date,
            ],
            'expenses' => $expenses,
            'summary' => [
                'total_expense_items' => $expenses->count(),
                'total_amount' => $totalExpenses,
                'total_outstanding' => $totalOutstanding,
                'fully_settled' => $totalOutstanding == 0,
            ],
        ],200);
    }

    public function store(StoreExpenseRequest $request,Group $group,Meeting $meeting):JsonResponse
    {
        if ($meeting->group_id !== $group->id) {
            return response()->json([
                'message' => 'Meeting does not belong to this group.',
            ],404);
        }

        if ($meeting->status === 'cancelled') {
            return response()->json([
                'message' => 'Cannot record expenses for a cancelled meeting.',
            ],422);
        }

        return DB::transaction(function () use ($request,$group,$meeting) {
            $activeMembers = $group->members()
                ->where('status','active')
                ->get();

            $memberCount = $activeMembers->count();
            
            if ($memberCount === 0) {
                return response()->json([
                    'message' => 'No active members found to split expenses among.',
                ],422);
            }

            $totalAmount = $request->total_amount;
            $perMemberShare = round($totalAmount / $memberCount,2);

            $roundingDiff = $totalAmount - ($perMemberShare * $memberCount);

            $expense = Expense::create([
                'meeting_id' => $meeting->id,
                'description' => $request->description,
                'total_amount' => $totalAmount,
                'split_among' => $memberCount,
                'per_member_share' => $perMemberShare,
                'recorded_by' => $request->user()->id,
            ]);

            $shares = $activeMembers->map(function ($member,$index) use ($expense,$perMemberShare,$roundingDiff,$memberCount) {
                //add rounding difference to last member's share

                $share = ($index === $memberCount - 1)
                    ? $perMemberShare + $roundingDiff
                    :$perMemberShare;

                return [
                    'expense_id' => $expense->id,
                    'group_member_id' => $member->id,
                    'amount' => $share,
                    'is_paid' => false,
                    'amount_paid' => 0.00,
                    'created_at' => now(),
                    'updated_at' => now(),
                ];    
            })->toArray();

            ExpenseShare::insert($shares);

            $meeting->update([
                'total_expenses' => $meeting->total_expenses + $totalAmount,
            ]);

            return response()->json([
                'message' => 'Expense recorded and split among members successfully.',
                'expense' => $this->formatExpense(
                    $expense->load(['shares.groupMember.user','recorder:id,name'])
                ),
            ],201);
        });
    }

    public function show(Group $group,Meeting $meeting,Expense $expense):JsonResponse
    {
        if ($meeting->group_id !== $group->id) {
            return response()->json([
                'message' => 'Meeting does not belong to this group.',
            ],404);
        }

        if ($expense->meeting_id !== $meeting->id) {
            return response()->json([
                'message' => 'Expense does not belong to this meeting.',
            ],404);
        }

        return response()->json([
            'expense' => $this->formatExpense(
                $expense->load(['shares.groupMember.user','recorder:id,name'])
            ),
        ],200);
    }

    public function update(UpdateExpenseRequest $request,Group $group,Meeting $meeting,Expense $expense):JsonResponse
    {
        if ($meeting->group_id !== $group->id) {
            return response()->json([
                'message' => 'Meeting does not belong to this group.',
            ],404);
        }
        if ($expense->meeting_id !== $meeting->id) {
            return response()->json([
                'message' => 'Expense does not belong to this meeting.',
            ],404);
        }

        if ($meeting->status !== 'in_progress') {
            return response()->json([
                'message'=>'Expenses can only be updated while the meeting is in progress.',
            ],422);
        }

        $paidShareExists = $expense->shares()->where('is_paid',true)->exists();
        if ($paidShareExists) {
            return response()->json([
                'message' => 'Cannot update expense. Some members have already paid their share.',
            ],422);
        }

        return DB::transaction(function () use ($request, $meeting, $expense) {
            $oldAmount = $expense->total_amount;
            $newAmount = $request->total_amount ?? $oldAmount;
            $memberCount = $expense->split_among;

            $expense->update([
                'description' => $request->description ?? $expense->description,
                'total_amount' => $newAmount,
                'per_member_share' => round($newAmount / $memberCount, 2),
            ]);

            if ($request->has('total_amount') && $newAmount !== $oldAmount) {
                $perMemberShare = round($newAmount / $memberCount, 2);
                $roundingDiff = $newAmount - ($perMemberShare * $memberCount);

                $shares = $expense->shares()->get();
                foreach ($shares as $index => $share) {
                    $newShare = ($index === $memberCount - 1)
                         ? $perMemberShare + $roundingDiff
                         : $perMemberShare;

                       $share->update(['amount' => $newShare]);  
                }

                $meeting->update([
                    'total_expenses' => $meeting->total_expenses - $oldAmount + $newAmount,
                ]);

            }

            return response()->json([
                'message' => 'Expense updated and shares recalculated successfully.',
                'expense' => $this->formatExpense(
                    $expense->fresh()->load(['shares.groupMember . user', 'recorder:id,name'])
                ),
            ],200);
        });
    }

    public function destroy(Group $group,Meeting $meeting,Expense $expense):JsonResponse
    {
        if ($meeting->group_id !== $group->id) {
            return response()->json([
                'message' => 'Meeting does not belong to this group.',
            ],404);
        }

        if ($expense->meeting_id !== $meeting->id) {
            return response()->json([
                'message' => 'Expense does not belong to this meeting.',
            ],404);
        }

        if ($meeting->status !== 'in_progress') {
            return response()->json([
                'message' => 'Expenses can only be deleted while the meeting is in progress.',
            ],422);
        }

        $paidShareExists = $expense->shares()->where('is_paid', true)->exists();
        if ($paidShareExists) {
            return response()->json([
                'meesage' => 'Cannot delete expense. Some members have already paid their share.',
            ],422);
        }

        return DB::transaction(function () use ($meeting,$expense) {
            $amount = $expense->total_amount;

            $expense->shares()->delete();
            $expense->delete();

            $meeting->update([
                'total_expenses' => max(0, $meeting->total_expenses - $amount),
            ]);

            return response()->json([
                'message' => 'Expense deleted and shares removed successfully.',
            ],200);
        });
    }

    public function markSharePaid(MarkExpenseSharePaidRequest $request,Group $group,Meeting $meeting,Expense $expense,ExpenseShare $share):JsonResponse
    {
        if ($meeting->group_id !== $group->id) {
            return response()->json([
                'message' => 'Meeting does not belong to this group.',
            ],404);
        }

        if ($expense->meeting_id !== $meeting->id) {
            return response()->json([
                'message' => 'Expense does not belong to this meeting.',
            ],404);
        }

        if ($share->expense_id !== $expense->id) {
            return response()->json([
                'message' => 'Share does not belong to this expense.',
            ],404);
        }

        if ($share->is_paid) {
            return response()->json([
                'message' => 'This expense share has already been paid by '
                     . $share->groupMember->user->name . '.',
            ],422);
        }

        $share->update([
            'amount_paid' => $share->amount,
            'is_paid' => true,
            'paid_at' => now(),
            'paid_recorded_by' => $request->user()->id,
        ]);

        $allSharesPaid = $expense->shares()->where('is_paid', false)->doestExist();

        return response()->json([
            'message' =>'Expense  share paid successfully.',
            'share' => [
                'member_name' => $share->groupMember->user->name,
                'total_owed' => $share->amount,
                'amount_paid' => $share->amount,
                'balance_due' => 0.00,
                'is_paid' => true,
                'paid_at' => $share->paid_at,
            ],
            'expense_status' => [
                'description' => $expense->description,
                'total_amount' => $expense->total_amount,
                'fully_settled' => $allSharesPaid,
                'message' => $allSharesPaid
                     ? 'All members have paid their share. Expense fully settled.'
                     : 'Expense not yet fully settled. Some members still owe.',
            ],
        ],200);
    }

    public function outstandingShares(Group $group):JsonResponse
    {
        $outstanding = ExpenseShare::whereHas('expense.meeting', function ($q) use ($group) {
            $q->where('group_id', $group->id);
        })
        ->where('is_paid',false)
        ->with([
            'groupMember.user',
            'expense.meeting:id,meeting_date,meeting_number',
        ])
        ->get()
        ->groupBy('group_member_id')
        ->map(function ($shares) {
            $member = $shares->first()->groupMember;
            return [
                'member_name' => $member->user->name,
                'group_role' => $member->group_role,
                'total_outstanding' => $shares->sum(fn($s) => $s->amount - $s->amount_paid),
                'unpaid_shares' => $shares->map(fn($s) => [
                    'meeting_date' => $s->expense->meeting->meeting_date,
                    'meeting_number' => $s->expense->meeting->meeting_number,
                    'description' => $s->expense->description,
                    'amount_owed' => $s->amount,
                    'amount_paid' => $s->amount_paid,
                    'balance' => $s->amount - $s->amount_paid,
                ]),
            ];
        })
        ->values();

        return response()->json([
            'group' => $group->only('id','name'),
            'outstanding_shares' => $outstanding,
            'total_outstanding_kes' => $outstanding->sum('total_outstanding'),
        ],200);
    }

    private function formatExpense(Expense $expense): array 
    {
        $shares = $expense->shares ?? collect();
        $totalPaid = $shares->sum('amount_paid');
        $outstandingAmount = $expense->total_amount - $totalPaid;

        return [
            'id' => $expense->id,
            'description' => $expense->description,
            'total_amount' => $expense->total_amount,
            'split_among' => $expense->split_among,
            'per_member_share' => $expense->per_member_share,
            'recorded_by' => $expense->recorder?->name,
            'created_at' => $expense->created_at,
            'outstanding_amount' => round($outstandingAmount, 2),
            'fully_settled' => $outstandingAmount <= 0,
            'shares' => $shares->map(fn($share) => [
                'id' => $share->id,
                'member_name' => $share->groupMember?->user?->name,
                'amount_owed' => $share->amount,
                'is_paid' => $share->is_paid,
                'paid_at' =>$share->paid_at,
            ]),
        ];
    }
}

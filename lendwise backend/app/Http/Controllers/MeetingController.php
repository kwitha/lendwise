<?php

namespace App\Http\Controllers;

use App\Http\Requests\Meeting\CloseMeetingRequest;
use App\Http\Requests\Meeting\StoreMeetingRequest;
use App\Http\Requests\Meeting\UpdateMeetingRequest;
use App\Models\Group;
use App\Models\Meeting;
use App\Models\Saving;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;


class MeetingController extends Controller
{
    public function index(Request $request,Group $group): JsonResponse
    {
        $meetings = $group->meetings()
             ->withCount([
                'savings',
                'savings as present_count' =>fn($q) => $q->where('is_present',true),
                'loans',
                'expenses',

             ])
             ->orderByDesc('meeting_date')
             ->paginate(20);

             return response()->json([
                'group' => $group->only('id','name','status','has_arrears'),
                'meetings' => $meetings,
             ],200);
    }

    public function store(StoreMeetingRequest $request,Group $group):JsonResponse
    {
        if ($group->status !== 'active') {
            return response()->json([
                'message' => 'Only active groups can hold meetings.'
                    ."This group is currently '{$group->status}'.",
            ],422);
        }

        $openMeeting = $group->meetings()
              ->whereIn('status', ['scheduled','in_progress'])
              ->first();

              if ($openMeeting) {
                return response()->json([
                    'message' => 'There is already an open meeting for this group on'
                            .$openMeeting->meeting_date 
                            . '. Please close it before opening a new one.',
                ],422);
              }

              return DB::transaction(function () use ($request,$group) {
                $lastMeeting = $group->meetings()->latest('meeting_number')->first();
                $meetingNumber = $lastMeeting ? $lastMeeting->meeting_number + 1: 1;

                $meeting = Meeting::create([
                    'group_id'  => $group->id,
                    'meeting_date' => $request->meeting_date,
                    'meeting_number' =>$meetingNumber,
                    'status' => 'in_progress',
                    'disbursement_allowed' => false,
                    'total_savings_collected' => 0.00,
                    'total_repayments_collected' =>0.00,
                    'total_expenses' => 0.00,
                    'recorded_by' => $request->user()->id,
                    'started_at' =>now(),
                ]);

                $activeMembers = $group->members()->where('status','active')->get();

                $savingSlots = $activeMembers->map(fn($member) => [
                    'meeting_id' => $meeting->id,
                    'group_member_id' => $member->id,
                    'amount' => 0.00,
                    'is_present' => false,
                    'running_balance' => $member->total_savings,
                    'recorded_by' => $request->user()->id,
                    'created_at' => now(),
                    'updated_at' => now(),
                ])->toArray();

                Saving::insert($savingSlots);

                return response()->json([
                    'message' => "Meeting #{$meetingNumber} opened successfully.",
                    'meeting' => $meeting->load('recorder:id,name'),
                    'members_count' => $activeMembers->count(),
                    'next_step' => 'Record savings for each member via POST /groups/{group}/meetings/{meeting}/savings/{member}',
                ],201);
              });
    }

    public function show(Request $request,Group $group,Meeting $meeting): JsonResponse
    {
        if ($meeting->group_id !== $group->id) {
            return response()->json(['message' => 'Meeting does not belong to this group.'],404);
        }

        $user = $request->user();

        $meeting->load([
            'savings.groupMember.user',
            'expenses.shares.groupMember.user',
            'loans.groupMember.user',
        ]);
        $savingsSummary = $meeting->savings->map(fn($s) => [
            'member_name' => $s->groupMember->user->name,
            'group_role' => $s->groupMember->group_role,
            'amount_saved' => $s->amount,
            'is_present' => $s->is_present,
            'running_balance' => $s->running_balance,
        ]);

        $allSaved = $meeting->savings->every(fn($s) => $s->is_present);

        $expensesSummary = null;
        $isTreasurerRole = in_array($user->role->value, ['admin','loan_officer','chairperson','treasurer','secretary']);

        if ($isTreasurerRole) {
            $expensesSummary = $meeting->expenses->map(fn($e) => [
                'description' => $e->description,
                'total_amount' => $e->total_amount,
                'per_member_share' => $e->per_member_share,
                'shares' => $e->shares->map(fn($shares) => [
                    'member' => $shares->groupMember->user->name,
                    'amount' => $shares->amount,
                    'is_paid' => $shares->is_paid,
                ]),
            ]);
        }

        return response()->json([
            'meeting' => [
                  'id' =>$meeting->id,
                  'meeting_number' => $meeting->meeting_number,
                  'meeting_date' => $meeting->meeting_date,
                  'status' => $meeting->status,
                  'disbursement_allowed' => $meeting->disbursement_allowed,
                  'total_savings_collected' => $meeting->total_savings_collected,
                  'total_repayments_collected' => $meeting->total_repayment_collected,
                  'total_expenses' => $meeting->total_expenses,
                  'minutes' => $meeting->minutes,
                  'started_at' => $meeting->started_at,
                  'closed_at' => $meeting->closed_at,
        ],
        'savings_summary' => $savingsSummary,
        'all_members_saved' => $allSaved,
        'disbursement_gate' => [
            'allowed' => $meeting->disbursement_allowed,
            'reason' => $allSaved
                ? 'All members have saved. Loans can be disbursed.'
                : 'Not all members have saved.Loan disbursement is blocked.',
        ],
        'expenses_summary' => $expensesSummary,
        ],200);
    }

    public function update(UpdateMeetingRequest $request,Group $group,Meeting $meeting):JsonResponse
    {
        if ($meeting->group_id !== $group->id) {
            return response()->json(['message' => 'Meeting does not belong to this group.'],404);
        }

        if ($meeting->status === 'completed') {
            return response()->json([
                'message' => 'Cannot update a completed meeting.',
            ],422);
        }

        $meeting->update($request->validated());

        return response()->json([
            'message' => 'Meeting updated successfully.',
            'meeting' => $meeting->fresh(),
        ],200);
    }

    public function close(CloseMeetingRequest $request,Group $group,Meeting $meeting):JsonResponse
    {
        if ($meeting->group_id !== $group->id) {
            return response()->json(['message' => 'Meeting does not belong to this group.'],404);
        }

        if ($meeting->status === 'completed') {
            return response()->json(['message' => 'Meeting is already completed.'],422);
        }

        if ($meeting->status === 'cancelled') {
            return response()->json(['message' => 'Cannot close  a cancelled meeting.'],422);
        }
    

    return DB::transaction(function () use ($request, $group,$meeting) {
        $savings = $meeting->savings()->get();
        $totalMembers = $savings->count();
        $savedMembers = $savings->where('is_present', true)->count();
        $allSaved = $totalMembers === $savedMembers;

        $totalSavings = $savings->sum('amount');
        $overdueAdvice = \App\Models\LoanPaymentAdvice::whereHas('loan',function ($q) use ($group) {
            $q->where('group_id', $group->id);
      
    })
    ->where('due_date', $meeting->meeting_date)
    ->whereIn('status', ['pending','partially_paid'])
    ->get();

    $arrearsCreated = 0;

    foreach ($overdueAdvice as $advice) {
        $shortfall = $advice->amount_due - $advice->amount_paid;

        if ($shortfall > 0) {
            $advice->update([
                'shortfall' => $shortfall,
                'status' => 'arrears',
            ]);

            \App\Models\Arrear::create([
                'loan_id' => $advice->loan_id,
                'group_id' => $group->id,
                'meeting_id' => $meeting->id,
                'loan_payment_advice_id' => $advice->id,
                'amount' => $shortfall,
                'outstanding' => $shortfall,
                'status' => 'open',
            ]);

            $arrearsCreated++;
        }
    }

    if ($arrearsCreated > 0) {
        $group->update(['has_arrears' => true, 'status' => 'suspended']);
    }

    $totalRepayments = \App\Models\LoanRepayment::where('meeting_id', $meeting->id)
              ->sum ('amount_paid');
        $totalExpenses = $meeting->expenses()->sum('total_amount');
        
        $meeting->update([
            'status' => 'completed',
            'minutes' => $request->minutes,
            'disbursement_allowed' => $allSaved,
            'total_savings_collected' => $totalSavings,
            'total_repayments_collected' => $totalRepayments,
            'total_expenses' =>$totalExpenses,
            'closed_at' => now(),
        ]);

        return response()->json([
            'message' => 'Meeting closed successfully.',
            'summary' => [
                'meeting_number' => $meeting->meeting_number,
                'meeting_date' => $meeting->meeting_date,
                'total_members' => $totalMembers,
                'members_saved' => $savedMembers,
                'all_members_saved' => $allSaved,
                'total_savings_collected' => $totalSavings,
                'total_repayments_collected' => $totalRepayments,
                'total_expenses' => $totalExpenses,
                'arrears_created' => $arrearsCreated,
                'group_suspended' => $arrearsCreated > 0,
            ],
        ],200);

       });  
       }
       
       public function cancel(Request $request,Group $group,Meeting $meeting):JsonResponse
       {
        if ($meeting->group_id !== $group->id) {
            return response()->json(['message' => 'Meeting does not belong to this group.'],404);
        }

        if ($meeting->status === 'completed') {
            return response()->json(['message' => 'Cannot cancel a completed meeting.'],422);
        }

        if ($meeting->status === 'cancelled') {
            return response()->json(['message' => 'Meeting is already cancelled.'],422);
        }

        $savingsRecorded = $meeting->savings()
            ->where('amount', '>',0)
            ->exists();

            if ($savingsRecorded) {
                return response()->json([
                    'message' => 'Cannot cancel this meeting. Savings have already been recorded.'
                         . 'Please reverse the savings first.',
                ],422);
            }
             $meeting->update([
                'status' => 'cancelled',
                'closed_at' => now(),
             ]);

             return response()->json([
                'message' => 'Meeting cancellled sucessfully.',
             ],200);
       }

       public function disbursementGate(Group $group, Meeting $meeting): JsonResponse
       {
        if ($meeting->group_id !== $group->id) {
            return response()->json(['message' => 'Meeting does not belong to this group.'],404);
        }

        $savings = $meeting->savings()
            ->with('groupMember.user')
            ->get();

            $saved = $savings->where('is_present', true);
            $notSaved = $savings->where('is_present', false);
            $allSaved = $notSaved->isEmpty();

            return response()->json([
                'disbursement_allowed' => $allSaved,
                'message' => $allSaved
                    ? 'All members have saved.Loan disbursement is allowed.'
                    : 'The following members have not yet saved. Disbursement is blocked until all members save.',

                'saved_member' => $saved->map(fn($s) => [
                    'name' => $s->groupMember->user->name,
                    'amount_saved' => $s->amount,
                ]),
                'pending_member' => $notSaved->map(fn($s)=> [
                    'name' => $s->groupMember->user->name,
                    'amount_saved' => $s->amount,
                ]),
                'summary' => [
                    'total_members' => $savings->count(),
                    'saved' =>$saved->count(),
                    'pending' => $notSaved->count(),
                ],  
            ],200);
       }
       }

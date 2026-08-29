<?php

namespace App\Http\Controllers;

use App\Http\Requests\Saving\RecordSavingRequest;
use App\Models\Group;
use App\Models\GroupMember;
use App\Models\Meeting;
use App\Models\Saving;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class SavingController extends Controller
{
    public function index(Group $group,Meeting $meeting): JsonResponse
    {
        if ($meeting->group_id !== $group->id) {
            return response()->json([
                'message' => 'Meeting does not belong to this group.',
            ],404);
        }

        $savings = $meeting->savings()
           ->with('groupMember.user')
           ->get()
           ->map(fn($s) => [
            'id' => $s->id,
            'member_id' => $s->group_member_id,
            'member_name' => $s->groupMember->user->name,
            'group_role' => $s->groupMember->group_role,
            'amount_saved' => $s->amount,
            'is_present' => $s->is_present,
            'running_balance' => $s->running_balance,
           ]);

           $totalSaved = $savings->sum('amount_saved');
           $savedCount = $savings->where('is_present',true)->count();
           $pendingCount = $savings->where('is_present',false)->count();
           $allSaved = $pendingCount === 0;

           return response()->json([
            'meeting' => [
                'id' => $meeting->id,
                'meeting_number' => $meeting->meeting_number,
                'meeting_date' => $meeting->meeting_date,
                'status' => $meeting->status,
            ],
            'savings' => $savings,
            'disbursement_allowed' => $allSaved,
            'summary' => [
                'total_member' => $savings->count(),
                'members_saved' =>$savedCount,
                'members_pending' => $pendingCount,
                'total_collected' => $totalSaved,
            ],
           ],200);
    }

    public function record(RecordSavingRequest $request,Group $group,Meeting $meeting,GroupMember $member):JsonResponse
    {
        if ($meeting->group_id !== $group->id) {
            return response()->json([
                'message' => 'Meeting does not belong to this group.',
            ],404);
        }

        if ($member->group_id !== $group->id) {
            return response()->json([
                'member' => 'Member does not belong to this group.',
            ],404);
        }

        if ($meeting->status !== 'in_progress') {
            return response()->json([
                'message' => 'Savings can only be recorded for meetings that are in progress.',
            ],422);
        }

        if ($member->status !== 'active') {
            return response()->json([
                'message' => 'Savings can only be recorded for active members.',
            ],422);
        }

        $saving = Saving::where('meeting_id', $meeting->id)
            ->where('group_member_id', $member->id)
            ->first();

            if (!$saving) {
                return response()->json([
                    'message' => 'No saving slot found for this member in this meeting.',
                ],404);
            }

            if ($saving->is_present) {
                return response()->json([
                    'message' => 'Saving has already been recorded for this member in this meeting.'
                         . 'Use the update endpoint to correct it.',
                ],422);
            }

            return DB::transaction(function () use ($request,$meeting,$member,$saving,$group) {
                $amount = $request->amount;
                $newBalance = $member->total_savings + $amount;

                $saving->update([
                    'amount' => $amount,
                    'is_present' => true,
                    'running_balance' => $newBalance,
                    'recorded_by' => $request->user()->id,
                ]);

                $member->update(['total_savings' => $newBalance]);
                $meeting->increment('total_savings_collected', $amount);
                $allSaved = !Saving::where('meeting_id', $meeting->id)
                     ->where('is_present',false)
                     ->exists();

                  if ($allSaved) {
                    $meeting->update(['disbursement_allowed' => true]);
                  }  
                  
                  return response()->json([
                    'message' => 'Saving recorded successfully.',
                    'saving' => [
                        'member_name' => $member->user->name,
                        'amount_saved' => $amount,
                        'running_balance' => $newBalance,
                        'is_present' => true,
                    ],
                    'disbursement_allowed' => $allSaved,
                    'disbursement_message' => $allSaved
                         ? 'All members have saved. Loan disbursement is now allowed.'
                         : 'Waiting for remaining members to save before disbursement is allowed.',
                  ],200);
            });
    }

    public function update(RecordSavingRequest $request,Group $group,Meeting $meeting,GroupMember $member):JsonResponse
    {
        if ($meeting->group_id !== $group->id) {
            return response()->json([
                'message' => 'Meeting does not belong to this group.',
            ],404);
        }

        if ($member->group_id !== $group->id) {
            return response()->json([
                'message' => 'Member does not belong to this group.',
            ],404);
        }

        if ($meeting->status !== 'in_progress') {
            return response()->json([
                'message' => 'Savings can only be updated while the meeting is in progress.',
            ],422);
        }

        $saving = Saving::where('meeting_id', $meeting->id)
            ->where('group_member_id', $member->id)
            ->first();

            if (!saving) {
                return response()->json([
                    'message' =>'No saving record found for this member in this meeting.',
                ],404);
            }

            if (!$saving->is_present) {
                return response()->json([
                    'message' => 'No saving has been recorded yet for this member.'
                           . 'Use the record endpoint first.',
                ],422);
            }

            return DB::transaction(function () use ($request,$meeting,$member,$saving){
                $oldAmount = $saving->amount;
                $newAmount = $request->amount;
                $difference = $newAmount - $oldAmount;

                $newBalance = $member->total_savings + $difference;

                $saving->update([
                    'amount' => $newAmount,
                    'running_balance' => $newBalance,
                    'recorded_by' =>$request->user()->id,
                ]);

                $member->update(['total_saving' => $newBalance]);

                $meeting->update([
                    'total_savings_collected' => $member->total_savings_collected + $difference,
                ]);

                return response()->json([
                    'message' => 'Saving updated successfully.',
                    'saving' => [
                        'member_name' => $member->user->name,
                        'old_amount' => $oldAmount,
                        'new_amount' => $newAmount,
                        'difference' => $difference,
                        'running_balance' => $newBalance,
                    ],
                ],200);
            });
    }

    public function markAbsent(Request $request,Group $group,Meeting $meeting,GroupMember $member):JsonResponse
    {
        if ($meeting->group_id !== $group->id) {
            return response()->json([
                'message' => 'Meeting does not belong to this group.',
            ],404);
        }

        if ($member->group_id !== $group->id) {
            return response()->json([
                'message' =>'Member does not belong to this group.',
            ],404);
        }

        if ($meeting->status !== 'in_progress') {
            return response()->json([
                'message' => 'Attendance can only be updated while meeting is in progress.',
            ],422);
        }

        $saving = Saving::where('meeting_id',$meeting->id)
            ->where('group_member_id',$member->id)
            ->first();

            if (!$saving) {
                return response()->json([
                    'message' => 'No saving slot found for this member.',
                ],404);
            }

            if ($saving->is_present && $saving->amount > 0) {
                return DB::transaction(function () use ($request,$meeting,$member,$saving) {
                    $oldAmount = $saving->amount;
                    $newBalance = $member->total_savings - $oldAmount;

                    $saving->update([
                        'amount' => 0.00,
                        'is_present' => false,
                        'running_balance' => $newBalance,
                        'recorded_by' => $request->user()->id,
                    ]);

                    $member->update(['total_savings' => $newBalance]);
                    $meeting->update([
                        'total_savings_collected' => max(0, $meeting->total_savings_collected - $oldAmount),
                        'disbursement_allowed' => false,
                    ]);

                    return response()->json([
                        'message' => 'Member marked as absent.Saving reversed.',
                        'disbursement_allowed' => false,
                        'disbursement_message' => 'Disbursement is now blocked because not all members have saved.',
                        'saving' => [
                            'member_name' => $member->user->name,
                            'amount_reversed' => $oldAmount,
                            'running_balance' => $newBalance,
                            'is_present' => false,
                            
                        ],
                    ],200);
                });
            }

            $saving->update([
                'is_present' => false,
                'recorded_by' => $request->user()->id,
            ]);

            $meeting->update(['disbursement_allowed' => false]);

            return response()->json([
                'message' => 'Member marked as absent.',
                'disbursement_allowed' => false,
            ],200);
    }

    public function groupSavingsSummary(Request $request,Group $group):JsonResponse
    {
        $user = $request->user();

        if (!in_array($user->role->value, [
            'admin','loan_officer','chairperson','treasurer','secretary'
        ])) {
            return response()->json([
                'message' => 'You do not have permission to view the savings summary.',
            ],403);
        }

        $members = $group->members()
             ->with('user')
             ->where('status','active')
             ->get();

        $totalMeetings = $group->meetings()
              ->where('status','completed')
              ->count();
         
        $summary = $members->map(function ($member) use ($totalMeetings) {
            $meetingsAttended = $member->savings()
                 ->where('is_present',true)
                 ->count();

            $meetingsMissed = $totalMeetings - $meetingsAttended;
            
            $attendanceRate = $totalMeetings > 0
                   ? round(($meetingsAttended / $totalMeetings) * 100, 1)
                   : 0;

             return [
                'member_name' => $member->user->name,
                'group_role' => $member->group_role,
                'total_savings' => $member->total_savings,
                'meetings_attended' => $meetingsAttended,
                'meetings_missed' => $meetingsMissed,
                'attendance_rate' => $attendanceRate . '%',
                'qualifies_circle1' => $member->total_savings >= 500,
                'qualifies_circle2' => $member->total_savings >= 600,
             ];      
        });
        
        return response()->json([
            'group' => $group->only('id','name','circle_level'),
            'total_meetings' => $totalMeetings,
            'members_summary' => $summary,
            'group_total_savings' => $members->sum('total_savings'),
        ],200);
    }

    public function checkLoanQualification(Group $group,GroupMember $member):JsonResponse
    {
        if ($member->group_id !== $group->id) {
            return response()->json([
                'message' => 'Member does not belong to this group.',
            ],404);
        }

        $savings = $member->total_savings;
        $currentCircle = $member->current_circle;
        $memberCount = $group->members()->where('status','active')->count();

        $qualifiesCircle1 = $savings >= 500 && $memberCount >= 5;
        $qualifiesCircle2 = $savings >=600
             && $memberCount >= 6
             && $member->circle2_first_application_done
               ? $member->current_circle >= 2
               : false;

        return response()->json([
            'member' => $member->user->name,
            'total_savings' => $savings,
            'current_circle' => $currentCircle,
            'group_member_count' => $memberCount,
            'qualification' => [
                'circle_1' => [
                    'qualifies' => $qualifiesCircle1,
                    'min_savings_met' => $savings >= 500,
                    'min_members_met' => $memberCount >= 5,
                ],
                'circle_2' => [
                    'qualifies' => $qualifiesCircle2,
                    'min_savings_met' => $savings >= 600,
                    'min_member_met' => $memberCount >= 6,
                    'circle1_completed' => $currentCircle >= 2,
                ],
            ],
        ],200);       
    }
}

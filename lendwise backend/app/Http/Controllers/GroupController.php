<?php

namespace App\Http\Controllers;

use App\Http\Requests\Group\StoreGroupRequest;
use App\Http\Requests\Group\UpdateGroupRequest;
use App\Http\Requests\Group\ReassignOffcerRequest;
use App\Models\Group;
use App\Models\GroupReassignmentHistory;
use App\Models\LoanOfficer;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class GroupController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $user = $request->user();

        $groups = match ($user->role->value) {
            'admin' => Group::with(['loanOfficer.user'])
                  ->withCount('members')
                  ->latest()
                  ->get(),

            'loan_officer' => Group::with(['loanOfficer.user'])
                      ->withCount('members')
                      ->where('loan_officer_id', $user->loanOfficer->id)
                      ->orwhereHas('accessGrants', function ($q) use ($user) {
                        $q->where('loan_officer_id', $user->loanOfficer->id)
                              ->whereNull('revoked_at')
                              ->where(function ($q) {
                                $q->where('expires_at')
                                   ->orwhere('expires_at', '>',now());
                              });
                      })   
                      ->latest()
                      ->get(),
            default => Group::with(['loanOfficer.user'])
                 ->withCount('members')
                 ->whereHas('members', function ($q) use ($user) {
                    $q->where('user_id', $user->id)->where('status','active');
                 })
                 ->get(),          
                      
        };

        return response()->json(['groups'=> $groups],200);
    }

    public function store(StoreGroupRequest $request):JsonResponse
    {
        $user = $request->user();

        $loanOfficerId = $user->role->value === 'loan_officer'
            ?$user ->loanOfficer->id
            :$request->loan_officer_id;
        
        $group = Group::create([
            'loan_officer_id' => $loanOfficerId,
            'name'  =>$request->name,
            'meeting_day' => $request->meeting_day,
            'meeting_time' => $request->meeting_time,
            'meeting_venue' => $request->meeting_venue,
            'formed_at' => $request->formed_at ?? today(),
            'status' => 'training',//default
        ]);
        
        return response()->json([
            'message' => 'Group created successfully. Training can now begin.',
            'group' => $group->load('loanOfficer.user'),
        ],201);
    }

    public function show(Request $request,Group $group): JsonResponse
    {
        $user = $request->user();

        $group->load([
            'loanOfficer.user',
            'members.user',
            'trainingSessions',
        ]);

        $isTreasurerPageRole = in_array($user->role->value,[
            'chairperson', 'treasurer','secretary', 'loan_officer','admin'
        ]);

        $data = ['group' => $group];

        if($isTreasurerPageRole){
            $data['summary'] = [
                'total_savings' =>$group->members->sum('total_savings'),
                'active_loans' =>$group->activeLoans()->count(),
                'total_outstanding' =>$group->activeLoans()->sum('outstanding_balance'),
                'has_arrears' => $group->members->count(),
            ];
        }
        return response()->json($data,200);
    }

    public function update(UpdateGroupRequest $request, Group $group): JsonResponse
    {
        $user = $request->user();

        if($user->role->value === 'loan_officer') {
            if($group->loan_officer_id !== $user->loanOfficer->id) {
                return response()->json([
                    'message'=> 'You can only update groups assigned to you.',
                ], 403);
            }
        }

        $group->update($request->validated());

        return response()->json([
            'message' => 'Group updated successfully.',
            'group' => $group->fresh()->load('loanOfficer.user'),
        ],200);
    }

    public function reassignOfficer(ReassignOffcerRequest $request, Group $group): JsonResponse
    {
        return DB::transaction(function () use ($request, $group) {

        $oldOfficerId = $group->loan_officer_id;

        $group->update([
            'loan_officer_id' =>$request->new_loan_officer_id,
        ]);
        
        GroupReassignmentHistory:: create([
            'group_id' => $group->id,
            'old_loan_officer_id' => $oldOfficerId,
            'new_loan_officer_id' => $request->new_loan_officer_id,
            'reassigned_by' => $request->user()->id,
            'reason' =>$request->reason,
            'reassigned_at' => now(),
        ]);

        return response()->json([
            'message' => 'Group permanently reassigned to new loan officer.',
            'group' => $group->fresh()->load('loanOfficer.user'),
        ],200);
        });
    }

    public function activate(Request $request, Group $group): JsonResponse
    {
        if($group->status !== 'training'){
            return response()->json([
                'message' => 'Group is not in training status.',
            ],422);
        }

        $trainingSessions = $group->trainingSessions()->count();
        if ($trainingSessions < 3){
            return response()->json([
                'message' => "Training incomplete. {$trainingSessions} of 3 days completed.",
            ],422);
        }

        $day3 = $group->trainingSessions()->where('day_number', 3)->first();
        if (
            !$day3 ||
            !$day3->leaders_elected ||
            !$day3->meeting_day_set ||
            !$day3->rules_explained ||
            !$day3->products_explained
        ){
            return response()->json([
                'message' => 'Day3 training checklist is incomplete.All items must be ticked  before activation.',
                'checklist' =>[
                'leaders_elected' =>$day3?->leaders_elected ?? false,
                'meeting_day_set' =>$day3?->meeting_day_set ?? false,
                'rules_explained' => $day3?->rules_explained ?? false,
                'products_explained' =>$day3->products_explained ?? false,
                ],
            ],422);
        }

        $memberCount = $group->members()->where('status','active')->count();
        if ($memberCount <5){
            return response()->json([
                'message' =>"Group needs at least 5 active members. Currently has {$memberCount}.",
            ],422);
        }

        $hasChair = $group->members()->where('group_role', 'chairperson')->exists();
        $hasTreasurer =$group->members()->where('group_role','treasurer')->exists();
        $hasSecretary = $group->members()->where('group_role','secretary')->exists();

        if(!$hasChair || !$hasTreasurer || !$hasSecretary) {
            return response ()->json([
                'message' => 'Group must have a Chairperson, Treasurer,and Secretary elected before activation.',
                'leaders' =>[
                    'chairperson' => $hasChair,
                    'treasurer'=> $hasTreasurer,
                    'secretary'=>$hasSecretary,
                ],
            ],422);
        }

        $group->update([
            'status' => 'active',
            'training_completed_at' =>today(),
        ]);

        return response()->json([
            'message' => 'Group activated successfully.Members can now qualify for loans.',
            'group' => $group->fresh(),
        ],200);
    }

    public function suspend(Request $request, Group $group): JsonResponse
    {
        if($group->status === 'suspended') {
            return response()->json(['message' =>'Group is already suspended.'],422);
        }

        $group->update(['status' => 'Suspended', 'has_arrears'=>true]);

        return response()->json([
            'message' =>'Group suspended.No loan disbursements will be allowed until arrears are cleared.',
            'group' => $group->fresh(),
        ],200);
    }

    public function dissolve(Request $request, Group $group): JsonResponse
    {
        $activeLoans = $group->activeLoan()->count();

        if($activeLoans >0){
            return response()->json([
                'message'=>"Cannot dissolve group.There are {$activeLoans} active loan(s) that must be settled first.",

            ],422);
        }

        $group->update(['status'=>'dissolved']);

        return response()->json([
            'message'=>'Group dissolved successfully.',
        ],200);
    }

    public function reassignmentHistory(Group $group):JsonResponse
    {
        $history = $group->reassignmentHistory()
           ->with(['oldLoanOfficer.user','newLoanOfficer.user','reassignedBy'])
           ->latest('reassigned_at')
           ->get();

           return response()->json(['history'=> $history],200);
    }
}

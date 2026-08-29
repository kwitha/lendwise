<?php

namespace App\Http\Controllers;

use App\Http\Requests\GroupMember\AssignLeaderRequest;
use App\Http\Requests\GroupMember\StoreGroupMemberRequest;
use App\Http\Requests\GroupMember\UpdateGroupMemberRequest;
use App\Models\Group;
use App\Models\GroupMember;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Storage;

class GroupMemberController extends Controller
{
    public function index(Request $request, Group $group): JsonResponse
    {
        $user = $request->user();

        $members = $group->members()
            ->with(['users','loans' => function ($q){
                $q->whereIn('status',['active','disbursed','inactive'])
                ->select('id','group_member_id','amount','outstanding_balance','total_repayable','start_date','end_date','status','circle');

            }])
            ->where('status','active')
            ->get()
            ->map(function ($member) use ($user){
                $base = [
                    'id' => $member->id,
                    'name' =>$member->user->name,
                    'group_role' => $member->group_role,
                    'total_savings' => $member->total_savings,
                    'current_circle' => $member->current_circle,
                    'status' => $member->status,
                    'joined_at' => $member->joined_at,
                    'active_loans' => $member->loans,
                    
                ];

                if(in_array($user->role->value,[
                    'admin','loan_officer','chairperson','treasurer','secretary'
                ])){
                    $base['business_name'] = $member->business_name;
                    $base['business_location'] = $member->business_location;
                    $base['estimated_business_capital'] = $member->estimated_business_capital;
                    $base['business_permit_number'] = $member->business_permit_number;
                    $base['home_address'] = $member->home_address;
                    $base['collateral_description'] = $member->collateral_description;
                    $base['registration_fee_paid'] = $member->registration_fee_paid;
                    $base['mpesa_number'] = $member->user->mpesa_number;
                    $base['phone'] = $member->user->phone;
                }

                return $base;
            });

            return response()->json([
                'group' => $group->only('id','name','circle_level','status','has_arrears'),
                'members' => $members,
                'total' => $members->count(),
            ],200);
    }

    public function store(StoreGroupMemberRequest $request,Group $group): JsonResponse
    {
        if ($group->status === 'dissolved') {
            return response()->json([
                'message' => 'Cannot add members to a dissolved group.'
            ],422);
        }
        return DB::transaction(function () use ($request,$group){

        $photoPaths = [];
        if ($request->hasFile('collaterial_photos')) {
            foreach ($request->file('collateral_photos') as $photo) {
                $photoPaths[] = $photo->store("collateral/{$group->id}", 'public');
            }
        }

        $user = User::create([
            'name' =>$request->name,
            'email' =>$request->email,
            'password' =>Hash::make($request->password),
            'role' =>'member',
            'phone' =>$request->phone,
            'mpesa_number' =>$request->mpesa_number,
            'id_number' => $request->id_number,
            'is_active' => true,
        ]);

        $member = GroupMember:: create([
            'group_id' => $group->id,
            'user_id' => $user->id,
            'group_role' =>'member',
            'business_name' =>$request->business_name,
            'business_permit_number' =>$request->business_permit_number,
            'business_description' =>$request->business_description,
            'business_location' =>$request->business_location,
            'estimated_business_capital' =>$request->estimated_business_capital,
            'home_address' =>$request->home_address,
            'collaterial_description' =>$request->collaterial_description,
            'collaterial_photos' =>$photoPaths ?:null,
            'registration_fee_paid' =>$request->registration_fee_paid,
            'registration_fee_paid_at' =>$request->registration_fee_paid_at,
            'registration_fee_amount' =>500.00,
            'total_savings' =>0.00,
            'current_circle' =>1,
            'status' =>'pending',
            'joined_at' =>today(),
            
        ]);
        return response()->json([
            'message' => 'Member registered successfully.',
            'member' => $member->load('user'),
        ],201);
    });
        
    }

    public function show(Request $request, Group $group, GroupMember $member): JsonResponse
    {
        if ($member->group_id !== $group->id) {
            return response()->json(['message' => 'Member does not belong to this group.'],44);
        }

        $user = $request->user();

        if ($user->role->value === 'member' && $member->user_id !== $user->id){
            return response()->json(['message' =>'You can only view your own profile.'],403);
        }

        $member->load([
            'user',
            'loans' => fn($q) => $q->with('paymentAdvice'),
            'savings' => fn($q) => $q->with('meeting')->latest()->take(10),
        ]);

        return response()->json(['member' => $member],200);
    }

    public function update(UpdateGroupMemberRequest $request,Group $group,GroupMember $member): JsonResponse
    {
        if ($member->group_id !== $group->id) {
            return response()->json(['message' => 'Member does not belong to this group.'],400);
        }

        return DB::transaction(function () use ($request,$member){

        $userFields = array_filter([
            'name' => $request->name,
            'phone' => $request->phone,
            'mpesa_number' => $request->mpesa_number,
            'id_number' => $request->id_number,
        ]);

        if (!empty($userFields)){
            $member->user->update($userFields);
        }

        $photoPaths = $member->collateral_photos ?? [];
        if ($request->hasFile('collateral_photos')){
            foreach ($request->file('collateral_photos') as $photo){
                $photoPaths[] = $photo->store("collateral/{$member->group_id}", 'public');
            }
        }

        $member->update(array_filter([
            'business_name' => $request->business_name,
            'business_permit_number' => $request->business_permit_number,
            'business_description' => $request->business_description,
            'business_location' => $request->business_location,
            'estimated_business_capital' => $request->estimated_business_capital,
            'home_address' => $request->home_address,
            'collateral_description' => $request->collateral_description,
            'collateral_photos' => $photoPaths ?: null,
        ]));

        return response()->json([
            'message' => 'Member updated successfully.',
            'member' => $member->fresh()->load('user'),
        ],200);
        });
    }

    public function activate(Request $request,Group $group,GroupMember $member): JsonResponse
    {
        if ($member->group_id !== $group->id){
            return response()->json(['message' => 'Member does not belong to this group.'],404);
        }

        if ($member->status !== 'pending') {
            return response()->json(['message' => 'Member is not in pending status.'],422);
        }

        if (!$member->registration_fee_paid) {
            return response()->json([
                'member' => 'Member cannot be activated.Registration fee of KES 500 has not been paid.',
            ],422);
        }

        $member->update(['status' => 'active']);

        return response()->json([
            'message' => 'Member activated successfully.',
            'member' => $member->fresh()->load('user'),
        ],200);
    }

    public function assignRole(AssignLeaderRequest $request,Group $group,GroupMember $member): JsonResponse
    {
        if ($member->group_id !== $group->id) {
            return response()->json(['message' =>'Member does not belong to this group.'],404);
        }

        $newRole = $request->group_role;
        if ($member->group_role === $newRole){
            return response()->json([
                'message' => 'This member already has the'  . $newRole .  'role.',
            ],422);
        }

        if (in_array($newRole, ['chairperson','treasurer','secretary'])) {

        
            $existing = $group->members()
                   ->where('group_role', $newRole)
                   ->where('id', '!=', $member->id)
                   ->first();

                   if ($existing) {
                    return response()->json([
                        'message'=>ucfirst($newRole) . 'role is already assigned to' . $existing->user->name . '.Please remove their role first.',
                    ],422);
                   }
        }

        $oldRole = $member->group_role;
        $member->update(['group_role' => $newRole]);

        $globalRole = match ($newRole) {
            'chairperson' => 'chairperson',
            'treasurer' => 'treasurer',
            'secretary' => 'secretary',
            'member' => 'member',
        };

        $member->user->update(['role' => $globalRole]);

        return response()->json([
            'message' => "Member role updated from {$oldRole} to {$newRole} successfully.",
            'member' => $member->fresh()->load('user'),
        ],200);
        }

        public function suspend(Request $request, Group $group, GroupMember $member): JsonResponse
        {
            if ($member->group_id !== $group->id) {
                return response()->json([
                    'message' => 'Member does not  belong to this group.'
                ],404);
            }

            if ($member->status === 'suspended') {
                return response()->json([
                    'message' => 'Member is already suspended.'
                ],422);
            }

            $member->update(['status' => 'suspended']);

            return response()->json([
                'message' => 'Member suspended successfully.',
                'member' => $member->fresh(),
            ],200);
        }

        public function reinstate(Request $request, Group $group, GroupMember $member): JsonResponse
        {
            if ($member->group_id !== $group->id) {
                return response()->json(['message' => 'Member does not belong to this group.'],404);
            }

            if ($member->status !== 'suspended') {
                return response()->json(['message' => 'Message is not currently suspended.'],4220);
            }

            $member->update(['status' => 'active']);

            return response()->json([
                'message' => 'Member reinstated successfully.',
                'member' => $member->fresh(),
            ],200);
        }

        public function savingsHistory(Request $request, Group $group, GroupMember $member): JsonResponse
        {
            $user = $request->user();

            if ($user->role->value === 'member' && $member->user_id !== $user->id) {
                return response()->json(['message' => 'You can only view your own savings history.'],403);
            }

            $savings = $member->savings()
                  ->with('meeting:id,meeting_date,meeting_number')
                  ->latest('created_at')
                  ->get()
                  ->map(fn($s) =>[
                    'meeting_date' => $s->meeting->meeting_date,
                    'meeting_number' => $s->meeting->meeting_number,
                    'amount_saved' =>$s->amount,
                    'running_balance' =>running_balance,
                    'was_present' => $s->is_present,
                  ]);

                  return response()->json([
                    'member' =>$member->user->name,
                    'total_savings' => $member->total_savings,
                    'savings_history' => $savings,
                  ],200);
        }

        public function loadHistory(Request $request,Group $group,GroupMember $member):JsonResponse
        {
            $user = $request->user();

            if ($user->role->value === 'member' && $member->user_id !== $user->id) {
                return response()->json(['message' =>'You can only view your own loan history.'],403);
            }

            $loans = $member->loans()
                ->with('paymentAdvice')
                ->latest()
                ->get()
                ->map(fn($loan) => [
                    'application_number' => $loan->application_number,
                    'circle' => $loan->circle,
                    'amount' => $loan->amount,
                    'total_repayable' => $loan->total_repayable,
                    'weekly_installment' => $loan->weekly_installment,
                    'duration_weeks' => $loan->duration_weeks,
                    'interest_rate' => $loan->interest_rate,
                    'total_paid' => $loan->total_paid,
                    'outstanding_balance' => $loan->outstanding_balance,
                    'start_date' => $loan->start_date,
                    'end_date' => $loan->end_date,
                    'status' => $loan->status,
                    'payment_schedule' => $loan->payment_schedule,
                ]);

                return response()->json([
                    'member' => $member->user->name,
                    'total_loans' => $loans->count(),
                    'loan_history' => $loans,
                ],200);
        }
    }


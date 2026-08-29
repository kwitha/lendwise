<?php

namespace App\Http\Controllers;

use App\Http\Requests\Arrear\UpdateArrearRequest;
use App\Models\Arrear;
use App\Models\Group;
use App\Models\Notification;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class ArrearController extends Controller
{
    public function index(Request $request,Group $group):JsonResponse
    {
        $user = $request->user();

        if (!in_array($user->role->value, ['admin','loan_officer','chairperson','treasurer','secretary',]))
            {
                return response()->json([
                    'message' => 'You do not have permission to view arrears.',
                ],403);
            }

            $filter = $request->query('status','all');
            $query = Arrear::where('group_id', $group->id)
                ->with([
                    'loan.groupMember.user',
                    'meeting:id,meeting_date,meeting_number',
                    'loanPaymentAdvice:id,week_number,due_date,amount_due',
                ])
                ->latest();

            if ($filter !== 'all') {
                $query->where('status', $filter);
            }  
            
            $arrears = $query->get()->map(fn($a) => $this->formatArrear($a));
            $openTotal = Arrear::where('group_id', $group->id)
                ->where('status','open')
                ->sum('outstanding');
            $clearedTotal = Arrear::where('group_id', $group->id)
                 ->where('status','cleared')
                 ->sum('amount');
                 
            return response()->json([
                'group' => [
                    'id'   => $group->id,
                    'name'   => $group->name,
                    'has_arrears'   => $group->has_arrears,
                    'status'   => $group->status,
                ],
                'arrears' => $arrears,
                'summary' => [
                    'total_arrears'  => $arrears->count(),
                    'open_arrears'   => $arrears->where('status', 'open')->count(),
                    'cleared_arrears' => $arrears->where('status','cleared')->count(),
                    'total_open_amount' => $openTotal,
                    'total_cleared_amount' => $clearedTotal,
                    'group_suspended' => $group->status === 'suspended', 
                ], 
            ],200);     
    }

    public function show(Group $group,Arrear $arrear):JsonResponse
    {
        if ($arrear->group_id !== $group->id) {
            return response()->json([
                'message' => 'Arrear does not  belong to this group.',
            ],404);
        }

        $arrear->load([
            'loan.groupMember.user',
            'loan.paymentAdvice',
            'meeting:id,meeting_date,meeting_number',
            'loanPaymentAdvice:id,week_number,due_date,amount_due,amount_paid,status',
        ]);

        return response()->json([
            'arrear' => $this->formatArrear($arrear),
        ],200);
    }

    public function update(UpdateArrearRequest $request,Group $group,Arrear $arrear): JsonResponse
    {
        if ($arrear->group_id !== $group->id) {
            return response()->json([
                'message' => 'Arrear does not belong to this group.',
            ],404);
        } 

        if ($arrear->status === 'cleared') {
            return response()->json([
                'message' =>'This arrear has already been cleared.',
            ],422);
        }

        $amountRecovered = $request->amount_recovered;
        $totalArrear     = $arrear->amount;

        if ($amountRecovered > $totalArrear) {
            return response()->json([
                'message'  => "Amount recovered (KES " . number_format($amountRecovered)
                       . ") cannot exceed the total arrear amount (KES "
                       . number_format($totalArrear) . ").",
                'total_arrear' => $totalArrear,
                'max_recoverable' => $totalArrear,       
            ],422);
        }

        return DB::transaction(function () use ($request,$arrear,$group, $amountRecovered) {
            $outstanding = $arrear->amount - $amountRecovered;
            $isFullyPaid = $outstanding <= 0;

            $arrear->update([
                'recovery_method'  => $request->recovery_method,
                'amount_recovered' => $amountRecovered,
                'outstanding'      => max(0, $outstanding),
                'status'           => $isFullyPaid ? 'cleared' : 'open',
                'cleared_at'       => $isFullyPaid ? now() : null,
                'notes'            => $request->notes,
            ]);

            $response = [
                'message' => $isFullyPaid
                   ? 'Arrear fully cleared.'
                   : 'Arrear recovery updated. Outstanding balance remains.',
                'arrear' => $this->formatArrear($arrear->fresh()->load([
                    'loan.groupMember. user',
                    'meeting:id,meeting_date,meeting_number',
                    'loanPaymentAdvice:id,week_number,due_date,amount_due',
                ])),   
            ];

            if ($isFullyPaid) {
                $openArrears = Arrear::where('group_id', $group->id)
                     ->where('status', 'open')
                     ->count();
                
                if ($openArrears === 0) {
                    $group->update([
                        'has_arrears' => false,
                        'status'      => 'active',
                    ]);

                    $this->notifyGroupUnsuspended($group);

                    $response['group_status'] = [
                        'message' => 'All arrears cleared. Group has been reactivated.',
                        'has_arrears' => false,
                        'status' => 'active',
                    ];
                }else {
                    $response['group_status'] = [
                        'message' => "This arrear is cleared but the group still has "
                            . "{$openArrears} open arrear(s). "
                            . "Group remains suspended untill all arrears are cleared.",
                        'open_arrears'  => $openArrears,
                        'has_arrears' => true,
                        'status'      => 'suspended',    
                    ];
                }     
            }

            return response()->json($response,200);
        });
    }

    public function clear(Request $request,Group $group,Arrear $arrear):JsonResponse
    {
        if (!in_array($request->user()->role->value, ['admin','loan_officer'])) {
            return response()->json([
                'message' => 'Only admin or loan officer can manually clear an arrear.',
            ],403);
        }

        if ($arrear->group_id !== $group->id) {
            return response()->json([
                'message' => 'Arrear does not belong to this group.',
            ],404);
        }

        if ($arrear->status === 'cleared') {
            return response()->json([
                'message' => 'This arrear is already cleared.',
            ],422);
        }

        return DB::transaction(function () use ($request,$arrear,$group) {
            $arrear->update([
                'amount_recovered'  => $arrear->amount,
                'outstanding'       => 0.00,
                'recovery_method'   => $request->input('recovery_method','group_cover'),
                'status'            => 'cleared',
                'cleared_at'        => now(),
                'notes'             => $request->input('notes'),
            ]);

            $arrear->loanPaymentAdvice()->update([
                'amount_paid'   => $arrear->loanPaymentAdvice->amount_due,
                'shortfall'     => 0.00,
                'status'        => 'paid',
                'paid_at'       => now(),
            ]);

            $loan           = $arrear->loan;
            $newTotalPaid   = $loan->total_paid + $arrear->amount;
            $newOutstanding = $loan->outstanding_balance - $arrear->amount;

            if ($newOutstanding <= 0) {
                $loan->update([
                    'status'     => 'completed',
                    'total_paid' => $newTotalPaid,
                    'outstanding_balance' => 0.00,
                ]);
            } else {
                $loan->update([
                    'total_paid'    => $newTotalPaid,
                    'outstanding_balance' => $newOutstanding,
                ]);
            }

            $openArrears = Arrear::where('group_id',$group->id)
                  ->where('status','open')
                  ->count();

            $groupReactivated = false;
            
            if ($openArrears === 0) {
                $group->update([
                    'has_arrears'   => false,
                    'status'        => 'active',
                ]);
                $groupReactivated = true;
                $this->notifyGroupUnsuspended($group);
            }

            return response()->json([
                'message'      => 'Arrear manually cleared successfully.',
                'arrear'       => $this->formatArrear($arrear->fresh()->load([
                    'loan.groupMember.user',
                    'meeting:id,meeting_date,meeting_number',
                    'loanPaymentAdvice:id,week_number,due_date,amount_due',
                ])),
                'group_reactivated'   => $groupReactivated,
                'group_status'        => $groupReactivated
                    ? 'All arrears cleared. Group is now active.'
                    : "{$openArrears} arrear(s) still open. Group remains suspended.",   
            ], 200);
        });
    }

    public function systemWideArrear(Request $request): JsonResponse
    {
        $user = $request->user();

        $query = Arrear::where('status','open')
             ->with([
                'loan.groupMember.user',
                'group:id,name,loan_officer_id',
                'group.loanOfficer.user:id,name',
                'meeting:id,meeting_date',
                'loanPaymentAdvice:id,week_number,due_date,amount_due',
             ]);

        if ($user->role->value === 'loan_officer') {
            $query->whereHas('group', fn($q) =>
                 $q->where('loan_officer_id', $user->loanOfficer->id));
        }   
        
        $arrears = $query->latest()->get()
            ->groupBy('group_id')
            ->map(function ($groupArrears) {
                $firstArrear = $groupArrears->first();
                return [
                    'group_id'     => $firstArrear->group_id,
                    'group_name'     => $firstArrear->group->name,
                    'loan_officer'     => $firstArrear->group->loanOfficer->user->name,
                    'total_arrears'   => $groupArrears->count(),
                    'total_outstanding' => $groupArrears->sum('outstanding'),
                    'arrears'           => $groupArrears->map(fn($a) => $this->formatArrear($a)),
                ];
            })
            ->values();
        return response()->json([
            'open_arrears'          => $arrears,
            'total_groups_affected' => $arrears->count(),
            'total_outstanding_kes' => $arrears->sum('total_outstanding'), 
        ],200);    
    }

    public function memberArrears(Request $request,Group $group,$memberId):JsonResponse
    {
        $arrears = Arrear::where('group_id', $group->id)
            ->whereHas('loan', fn($q) => $q->where('group_member_id', $memberId))
            ->with([
                'loan:id,application_number,amount,circle',
                'meeting:id,meeting_date,meeting_number',
                'loanPayamentAdvice:id,week_number,due_date,amount_due',
            ])
            ->latest()
            ->get()
            ->map(fn($a) => $this->formatArrear($a));
        
        $totalArrears   = $arrears->sum('amount');
        $totalCleared   = $arrears->where('status','cleared')->sum('amount');
        $totalOpen      = $arrears->where('status','open')->sum('outstanding');
        
        return response()->json([
            'member_id'   => $memberId,
            'arrears'     => $arrears,
            'summary'     => [
                'total_arrear_incidents'  => $arrears->count(),
                'total_arrears_amount'    => $totalArrears,
                'total_cleared'           => $totalCleared,
                'total_outstanding'       => $totalOpen,
                'clean_record'            => $arrears->isEmpty(),    
            ],  
        ],200);
    }

    private function formatArrear(Arrear $arrear): array 
    {
        return [
            'id'                   => $arrear->id,
            'member_name'          => $arrear->loan->groupMember->user->name,
            'application_number'   => $arrear->loan->application_number,
            'circle'               => $arrear->loan->circle,
            'loan_amount'          => $arrear->loan->amount,
            'meeting_date'         => $arrear->meeting->meeting_date,
            'meeting_number'       => $arrear->meeting->meeting_number,
            'week_number'          => $arrear->loanPaymentAdvice->week_number,
            'due_date'             => $arrear->loanPaymentAdvice->due_date,
            'amount_due'           => $arrear->loanPaymentAdvice->amount_due,
            'arrear_amount'        => $arrear->amount,
            'amount_recovered'     => $arrear->amount_recovered,
            'outstanding'          => $arrear->outstanding,
            'recovery_method'      => $arrear->recovery_method,
            'status'               => $arrear->status,
            'cleared_at'           => $arrear->cleared_at,
            'notes'                => $arrear->notes,
            'created_at'           => $arrear->created_at,

        ];
    }

    private function notifyGroupUnsuspended(Group $group): void 
    {
        $loanOfficer = $group->loanOfficer;

        Notification::create([
            'user_id'          => $loanOfficer->user_id,
            'type'             => 'arrears_cleared',
            'channel'          => 'both',
            'recipient_phone'  => $loanOfficer->user->phone,
            'recipient_email'  => $loanOfficer->user->email,
            'message'          => "All arrears for group {$group->name} have been cleared. "
                . "The group has been reactivated. "
                . "Loan disbursements can now resume at the next meeting.",
            'notifiable_type'  => Group::class,
            'notifiable_id'    => $group->id,
            'status'           => 'pending',    
        ]);

        $members = $group->members()
           ->where('status','active')
           ->with('user')
           ->get();

        foreach ($members as $member) {
            Notification::create([
                'user_id'         => $member->user_id,
                'type'            => 'arrears_cleared',
                'channel'         => 'sms',
                'recipient_phone' => $member->user->mpesa_number,
                'recipient_email' => $member->user->email,
                'message'         => "Dear {$member->user->name}, all arrears for your group "
                   . "{$group->name} have been cleared. "
                   . "Your group is now active and loan disbursements can resume.",
                'notifiable_type'=> Group::class,
                'notifiable_id'  => $group->id,
                'status'         => 'pending',

            ]);
        }   
    }
}

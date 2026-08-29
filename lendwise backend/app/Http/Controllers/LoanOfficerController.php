<?php

namespace App\Http\Controllers;

use App\Models\LoanOfficer;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class LoanOfficerController extends Controller
{
     public function index(): JsonResponse
    {
        $officers = LoanOfficer::with('user')
            ->withCount('groups')
            ->get()
            ->map(function ($officer) {
                $activeLoans = $officer->groups()
                    ->with([
                        'members.loans' => function ($query) {
                            $query->where('status', 'active');
                        }
                    ])
                    ->get()
                    ->sum(function ($group) {
                        return $group->members->sum(function ($member) {
                            return $member->loans->count();
                        });
                    });

                return [
                    'id' => $officer->id,
                    'name' => $officer->user->name,
                    'groups_count' => $officer->groups_count,
                    'active_loans' => $activeLoans,
                ];
            });

        return response()->json([
            'officers' => $officers,
        ]);
    }

    public function deactivate(Request $request, LoanOfficer $officer): JsonResponse
    {
        $remainingGroups = $officer->groups()
            ->where('status', 'active')
            ->get(['groups.id', 'groups.name']);

        if ($remainingGroups->isNotEmpty()) {
            return response()->json([
                'message' => 'Cannot deactivate this officer. They still own active groups. Please permanently reassign these groups first.',
                'remaining_groups' => $remainingGroups,
            ], 409);
        }

        $officer->user->update([
            'is_active' => false,
        ]);

        return response()->json([
            'message' => 'Loan officer deactivated successfully.',
        ], 200);
    }
}
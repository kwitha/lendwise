<?php

namespace App\Http\Controllers;

use App\Http\Requests\OfficerDistribution\DistributeGroupsRequest;
use App\Http\Requests\OfficerDistribution\EndLeaveRequest;
use App\Models\Group;
use App\Models\GroupOfficerAccess;
use App\Models\GroupReassignmentHistory;
use App\Models\LoanOfficer;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class OfficerDistributionController extends Controller
{
    /**
     * Distribute groups from one officer to others.
     * type = "temporary" (leave cover) or "permanent" (resignation/reassignment).
     */
    public function distribute(DistributeGroupsRequest $request): JsonResponse
    {
        $fromOfficer = LoanOfficer::findOrFail($request->from_loan_officer_id);

        return DB::transaction(function () use ($request, $fromOfficer) {

            if ($request->type === 'temporary') {
                $batchId = Str::uuid();

                foreach ($request->distribution as $item) {
                    GroupOfficerAccess::create([
                        'leave_batch_id'            => $batchId,
                        'group_id'                  => $item['group_id'],
                        'loan_officer_id'           => $item['new_loan_officer_id'],
                        'original_loan_officer_id'  => $fromOfficer->id,
                        'granted_by'                => $request->user()->id,
                        'reason'                    => $request->reason,
                        'expires_at'                => $request->expires_at,
                    ]);
                }

                return response()->json([
                    'message'        => 'Groups temporarily distributed. Original officer retains full access.',
                    'leave_batch_id' => $batchId,
                ], 201);
            }

            // type === 'permanent'
            foreach ($request->distribution as $item) {
                $group = Group::findOrFail($item['group_id']);
                $oldOfficerId = $group->loan_officer_id;

                $group->update(['loan_officer_id' => $item['new_loan_officer_id']]);

                GroupReassignmentHistory::create([
                    'group_id'             => $group->id,
                    'old_loan_officer_id'  => $oldOfficerId,
                    'new_loan_officer_id'  => $item['new_loan_officer_id'],
                    'reassigned_by'        => $request->user()->id,
                    'reason'               => $request->reason,
                    'reassigned_at'        => now(),
                ]);
            }

            return response()->json([
                'message' => 'Groups permanently reassigned successfully.',
            ], 200);
        });
    }

    /**
     * End a leave period — bulk revoke all temporary grants in a batch.
     */
    public function endLeave(EndLeaveRequest $request): JsonResponse
    {
        $updated = GroupOfficerAccess::where('leave_batch_id', $request->leave_batch_id)
            ->whereNull('revoked_at')
            ->update([
                'revoked_at' => now(),
                'revoked_by' => $request->user()->id,
            ]);

        if ($updated === 0) {
            return response()->json([
                'message' => 'No active grants found for this leave batch.',
            ], 404);
        }

        return response()->json([
            'message'        => 'Leave ended. All temporary access grants revoked.',
            'grants_revoked' => $updated,
        ], 200);
    }

    /**
     * List all active leave batches — helps admin pick which one to end.
     */
    public function activeLeaves(): JsonResponse
    {
        $leaves = GroupOfficerAccess::whereNull('revoked_at')
            ->where(function ($q) {
                $q->whereNull('expires_at')->orWhere('expires_at', '>', now());
            })
            ->with(['group', 'loanOfficer.user', 'originalLoanOfficer.user'])
            ->get()
            ->groupBy('leave_batch_id')
            ->map(function ($grants) {
                $first = $grants->first();
                return [
                    'leave_batch_id'   => $first->leave_batch_id,
                    'officer_on_leave' => $first->originalLoanOfficer->user->name,
                    'reason'           => $first->reason,
                    'expires_at'       => $first->expires_at,
                    'groups_covered'   => $grants->map(fn ($g) => [
                        'group_id'        => $g->group_id,
                        'group_name'      => $g->group->name,
                        'covering_officer'=> $g->loanOfficer->user->name,
                    ]),
                ];
            })
            ->values();

        return response()->json(['active_leaves' => $leaves], 200);
    }
}
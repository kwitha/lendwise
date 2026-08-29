<?php

namespace App\Http\Middleware;

use App\Models\Group;
use Closure;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Symfony\Component\HttpFoundation\Response;

class CheckGroupMembership
{
    public function handle(Request $request, Closure $next): Response
    {
        $user = $request->user();

        /*
        |--------------------------------------------------------------------------
        | Debug
        |--------------------------------------------------------------------------
        */
        \Log::info('GROUP MIDDLEWARE DEBUG', [
            'user_id' => $user?->id,
            'role' => $user?->role?->value,
            'route_group' => $request->route('group'),
            'route_group_type' => gettype($request->route('group')),
        ]);

        /*
        |--------------------------------------------------------------------------
        | Admin has access to every group
        |--------------------------------------------------------------------------
        */
        if ($user->role->value === 'admin') {
            return $next($request);
        }

        /*
        |--------------------------------------------------------------------------
        | Resolve group
        |--------------------------------------------------------------------------
        |
        | Because Laravel uses implicit route model binding,
        | {group} may already be an App\Models\Group object.
        |
        */
        $routeGroup = $request->route('group');

        if ($routeGroup instanceof Group) {
            $group = $routeGroup;
        } else {
            $groupId = $routeGroup ?? $request->route('group_id');

            if (!$groupId) {
                return response()->json([
                    'message' => 'Group could not be resolved from this request.',
                ], 400);
            }

            $group = Group::find($groupId);

            if (!$group) {
                return response()->json([
                    'message' => 'Group not found.',
                ], 404);
            }
        }

        $groupId = $group->id;

        /*
        |--------------------------------------------------------------------------
        | Loan Officer
        |--------------------------------------------------------------------------
        */
        if ($user->role->value === 'loan_officer') {

            $loanOfficer = $user->loanOfficer;

            if (!$loanOfficer) {
                return response()->json([
                    'message' => 'Loan officer profile not found.',
                ], 403);
            }

            /*
            |--------------------------------------------------------------------------
            | Check permanent ownership
            |--------------------------------------------------------------------------
            */
            $ownsGroup = $loanOfficer->groups()
                ->where('groups.id', $groupId)
                ->exists();

            \Log::info('GROUP OWNERSHIP CHECK', [
                'user_id' => $user->id,
                'loan_officer_id' => $loanOfficer->id,
                'group_id' => $groupId,
                'owns_group' => $ownsGroup,
            ]);

            if ($ownsGroup) {
                return $next($request);
            }

            /*
            |--------------------------------------------------------------------------
            | Check temporary access grant
            |--------------------------------------------------------------------------
            */
            $hasGrant = DB::table('group_officer_accesses')
                ->where('group_id', $groupId)
                ->where('loan_officer_id', $loanOfficer->id)
                ->whereNull('revoked_at')
                ->where(function ($q) {
                    $q->whereNull('expires_at')
                        ->orWhere('expires_at', '>', now());
                })
                ->exists();

            \Log::info('GROUP ACCESS GRANT CHECK', [
                'user_id' => $user->id,
                'loan_officer_id' => $loanOfficer->id,
                'group_id' => $groupId,
                'has_grant' => $hasGrant,
            ]);

            if ($hasGrant) {
                return $next($request);
            }

            return response()->json([
                'message' => 'You are not assigned to this group. Contact the admin if you need access.',
            ], 403);
        }

        /*
        |--------------------------------------------------------------------------
        | Group Member / Chairperson / Treasurer / Secretary
        |--------------------------------------------------------------------------
        */
        $isMember = $user->groupMember()
            ->where('group_id', $groupId)
            ->where('status', 'active')
            ->exists();

        \Log::info('GROUP MEMBER CHECK', [
            'user_id' => $user->id,
            'group_id' => $groupId,
            'is_member' => $isMember,
        ]);

        if (!$isMember) {
            return response()->json([
                'message' => 'You do not belong to this group.',
            ], 403);
        }

        return $next($request);
    }
}
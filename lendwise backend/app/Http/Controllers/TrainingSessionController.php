<?php

namespace App\Http\Controllers;

use App\Http\Requests\TrainingSession\StoreTrainingSessionRequest;
use App\Http\Requests\TrainingSession\UpdateTrainingSessionRequest;
use App\Models\Group;
use App\Models\TrainingSession;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Js;


class TrainingSessionController extends Controller
{
    public function index(Request $request,Group $group): JsonResponse
    {
        $sessions = $group->trainingSessions()
              ->with('conductor:id,name,email')
              ->orderBy('day_number')
              ->get()
              ->map(fn($session) => [
                'id' => $session->id,
                'day_number' => $session->day_number,
                'session_date' => $session->session_date,
                'conducted_by' => $session->conducted_by,
                'topics_covered' => $session->topics_covered,
                'notes' => $session->notes,
                'checklist' => [
                    'leaders_elected' => $session->leaders_elected,
                    'meeting_day_set' => $session->meeting_day_set,
                    'rules_explained' => $session->rules_explained,
                    'products_explained' => $session->products_explained,
                ],
              ]);

              $completedDays = $sessions->count();
              $day3 = $sessions->firstWhere('day_number',3);
              $checklistDone = $day3 && collect($day3['checklist'])->every(fn($v) => $v === true);

              return response()->json([
                'group' => $group->only('id','name','status'),
                'training_sessions' => $sessions,
                'summary' => [
                    'days_completed' => $completedDays,
                    'days_remaining' => max(0,3 - $completedDays),
                    'training_completed' => $completedDays === 3 && $checklistDone,
                    'day3_checklist_done' => $checklistDone,
                    'training_completed_at' => $group->training_complete_at,
                ],
              ],200);
    }

    public function store(StoreTrainingSessionRequest $request, Group $group):JsonResponse
    {
        if ($group->status !== 'training'){
            return response()->json([
                'message' => 'This group is not currently in training status.',
            ],422);
        }

        return DB::transaction(function () use ($request,$group){
            $session = TrainingSession::create([
                'group_id' => $group->id,
                'day_number' => $request->day_number,
                'conducted_by' => $request->user()->id,
                'session_date' =>$request->session_date,
                'topics_covered' => $request->topics_covered,
                'notes' => $request->notes,
                'leaders_elected' =>$request->boolean('leaders_elected', false),
                'meeting_day_set' => $request->boolean('meeting_day_set',false),
                'rules_explained' =>$request->boolean('rules_explained',false),
                'products_explained' =>$request->boolean('products_explained',false),
            ]);

            $response = [
                'message' => "Day {$request->day_number} training session recorded successfully.",
                'session' => $session->load('conductor:id,name'),
            ];

            if ($request->day_number == 3) {
                $checklistComplete = 
                      $request->boolean('leaders_elected') &&
                      $request->boolean('meeting_day_set') &&
                      $request->boolean('rules_explained') &&
                      $request->boolean('products_explained');

                $memberCount = $group->members()->where('status', 'active')->count();
                $hasChair = $group->members()->where('group_role', 'chairperson')->exists();
                $hasTreasurer = $group->members()->where('group_role','treasurer')->exists();
                $hasSecretary = $group->members()->where('group_role', 'secretary')->exists();
                $leadersOk = $hasChair && $hasTreasurer && $hasSecretary;
                
                $readyToActivate = $checklistComplete && $memberCount >=5 && $leadersOk;

                $response['activation_eligibility'] = [
                    'ready_to_activate' => $readyToActivate,
                    'checklist_complete' => $checklistComplete,
                    'active_members' => $memberCount,
                    'min_members_met' => $memberCount >=5,
                    'leaders_elected' => [
                        'chairperson' => $hasChair,
                        'treasurer' => $hasTreasurer,
                        'secretary' => $hasSecretary,
                    ],
                ];

                if (!$readyToActivate) {
                    $response['message'] .= 'However, the  group is not yet ready for activation.'
                               .'Please review the activation eligibility details.';

                }else{
                    $response['message'] .= 'Training is completed.'
                            . 'You can now activate this group via POST /groups/{group}/activate.';
                }
            }

            return response()->json($response,201);
        });
    }

    public function show(Group $group, TrainingSession $trainingSession): JsonResponse
    {
        if($trainingSession->group_id !== $group->id) {
            return response()->json([
                'message' => 'Training session does not belong to this group.',
            ],404);
        }

        return response()->json([
            'session' => $trainingSession->load('conductor:id,name,email'),
        ],200);
    }

    public function update(UpdateTrainingSessionRequest $request, Group $group,TrainingSession $trainingSession): JsonResponse
    {
        if ($trainingSession->group_id !== $group->id) {
            return response()->json([
                'message' => 'Training session does not belong to this group.',
            ],404);
        }

        if (in_array($group->status,['active','dissolved'])) {
            return response()->json([
                'message' => 'Training sessions cannot be edited once the group is active.',
            ],422);
        }

        $trainingSession->update($request->validated());

        $response = [
            'message' => 'Training session updated successfully.',
            'session' => $trainingSession->fresh()->load('conductor:id,name'),
        ];

        if ($trainingSession->day_number ==3) {
            $checklistComplete =
                 $trainingSession->leaders_elected &&
                 $trainingSession->meeting_day_set &&
                 $trainingSession->rules_explained &&
                 $trainingSession->products_explained;

            $memberCount = $group->members()->where('status','active')->count();
            $leadersOk = $group->members()->whereIn('group_role', ['chairperson','treasurer','secretary'])
                   ->distinct('group_role')->count() === 3;
                   
            $response['activation_eligibility'] = [
                'ready_to_activate' => $checklistComplete && $memberCount >=5 && $leadersOk,
                'checklist_complete' => $checklistComplete,
                'active_members' => $memberCount,
                'min_member_met' => $memberCount >=5,
                'leaders_ok' => $leadersOk,
            ];       
        }

        return response()->json($response,200);
    }

    public function destroy(Group $group,TrainingSession $trainingSession): JsonResponse
    {
        if ($trainingSession->group_id !== $group->id) {
            return response()->json([
                'message' => 'Training session does not belong to this group.',
            ],404);
        }

        if ($group->status !== 'training') {
            return response()->json([
                'message' =>'Cannot delete a training session for a group that is no longer in training.',
            ],422);
        }

        $laterDayExists = TrainingSession::where('group_id', $group->id)
              ->where('day_number', '>', $trainingSession->day_number)
              ->exists();

        if ($laterDayExists) {
            return response()->json([
                'message' => "Cannot delete Day {$trainingSession->day_number}"
                     . "because a later training day has already been recorded."
                     . "Delete later day first.",
            ],422);
        } 
        
        $trainingSession->delete();

        return response()->json([
            'message' => "Day {$trainingSession->day_number} training session deleted successfully.",
        ],200);
    }
}

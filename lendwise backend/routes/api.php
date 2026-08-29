<?php

use App\Http\Controllers\AuthController;
use App\Http\Controllers\SavingController;
use App\Http\Controllers\TrainingSessionController;
use Illuminate\Support\Facades\Route;
use App\Http\Controllers\LoanOfficerController;
use App\Http\Controllers\OfficerDistributionController;
use App\Http\Controllers\GroupController;
use App\Http\Controllers\GroupMemberController;
use App\Http\Controllers\MeetingController;
use App\Http\Controllers\ExpenseController;
use App\Http\Controllers\LoanController;
use App\Http\Controllers\LoanApprovalController;
use App\Http\Controllers\LoanRepaymentController;
use App\Http\Controllers\ArrearController;
use App\Http\Controllers\MemberWithdrawalController;
use App\Http\Controllers\NotificationController;

Route::prefix('auth')->group(function () {
    Route::post('/login', [AuthController::class, 'login']);
});

Route::middleware(['auth:sanctum', 'role:admin'])->prefix('admin')->group(function () {
    Route::get('notifications/dashboard', [NotificationController::class, 'dashboard']);
    Route::post('/notifications/process', [NotificationController::class, 'processPending']);
    Route::post('/notifications/{notification}/retry', [NotificationController::class, 'retry']);
    Route::post('/notifications/send', [NotificationController::class, 'send']);
    
});

Route::prefix('auth')->middleware('auth:sanctum')->group(function () {

   
    Route::get('/me', [AuthController::class, 'me']);
    Route::post('/logout', [AuthController::class, 'logout']);
    Route::post('/logout-all', [AuthController::class, 'logoutAll']);
});

Route::middleware('auth:sanctum')->group(function () {

     Route::get('/notifications', [NotificationController::class, 'index']);
     Route::get('/notifications/{notification}', [NotificationController::class, 'show']);

    Route::get('/officers', [LoanOfficerController::class, 'index'])
        ->middleware('role:admin');

    Route::get('/my-approvals', [LoanApprovalController::class, 'myPendingApprovals']);     

    Route::post('/officers/distribute-groups', [OfficerDistributionController::class, 'distribute'])
        ->middleware('role:admin');

    Route::post('/officers/end-leave', [OfficerDistributionController::class, 'endLeave'])
        ->middleware('role:admin');

    Route::get('/officers/active-leaves', [OfficerDistributionController::class, 'activeLeaves'])
        ->middleware('role:admin');

    Route::post('/officers/{officer}/deactivate', [LoanOfficerController::class, 'deactivate'])
        ->middleware('role:admin');

    Route::get('/admin/loans/pending-disbursement', [LoanController::class, 'pendingDisbursement'])
        ->middleware('role:admin');

    Route::get('/admin/arrears', [ArrearController::class, 'systemWideArrear'])
        ->middleware('role:admin,loan_officer');

    Route::prefix('groups')->group(function () {
        Route::get('/', [GroupController::class, 'index'])
            ->middleware('role:admin,loan_officer');

        Route::post('/', [GroupController::class, 'store'])
            ->middleware('role:admin,loan_officer');

        Route::get('/{group}', [GroupController::class, 'show'])
            ->middleware('group.member');

        Route::put('/{group}', [GroupController::class, 'update'])
            ->middleware(['role:admin,loan_officer', 'group.member']);

        Route::post('/{group}/activate', [GroupController::class, 'activate'])
            ->middleware(['role:admin,loan_officer', 'group.member']);

        Route::post('/{group}/suspend', [GroupController::class, 'suspend'])
            ->middleware('role:admin');

        Route::post('/{group}/dissolve', [GroupController::class, 'dissolve'])
            ->middleware('role:admin');

        Route::post('/{group}/reassign-officer', [GroupController::class, 'reassignOfficer'])
            ->middleware('role:admin');

        Route::get('/{group}/reassignment-history', [GroupController::class, 'reassignmentHistory'])
            ->middleware('role:admin');

        Route::get('/loans/{loan}/approvals', [LoanApprovalController::class, 'index'])
            ->middleware('group.member');

        Route::post('/loans/{loan}/approve', [LoanApprovalController::class, 'act'])
            ->middleware('group.member');
           
    });

    Route::prefix('groups/{group}')->group(function () {

        Route::get('/loans', [LoanController::class, 'index'])
            ->middleware('group.member');

        Route::post('/loans', [LoanController::class, 'store'])
            ->middleware('group.member');

        Route::get('/loans/{loan}', [LoanController::class, 'show'])
            ->middleware('group.member');

        Route::post('/loans/{loan}/disburse', [LoanController::class, 'disburse'])
            ->middleware('role:admin');

        Route::post('/loans/{loan}/reapply', [LoanController::class, 'reapply'])
            ->middleware('group.member');

        Route::get('/loans/{loan}/payment-schdule', [LoanController::class, 'paymentSchedule'])
            ->middleware('group.member');

       

        Route::get('/admin/loans/all-pending-approvals', [LoanApprovalController::class, 'allPendingApprovals'])
            ->middleware('role:admin');

       

        Route::post('/auth/change-password', function (
            \Illuminate\Http\Request $request
        ) {
            $request->validate([
                'current_password' => 'required',
                'password' => 'required|min:8|confirmed',
            ]);

            $user = $request->user();

            if (!\Illuminate\Support\Facades\Hash::check(
                $request->current_password,
                $user->password
            )) {
                return response()->json([
                    'message' => 'Current password is incorrect.',
                ], 422);
            }

            $user->update([
                'password' => \Illuminate\Support\Facades\Hash::make(
                    $request->password
                ),
            ]);

            return response()->json([
                'message' => 'Password changed successfully.',
            ]);
        });
        
        
        Route::get('/members', [GroupMemberController::class, 'index'])
            ->middleware('group.member');

        Route::post('/members', [GroupMemberController::class, 'store'])
            ->middleware(['role:admin,loan_officer', 'group.member']);

        Route::get('/members/{member}', [GroupMemberController::class, 'show'])
            ->middleware('group.member');

        Route::put('/members/{member}', [GroupMemberController::class, 'update'])
            ->middleware(['role:admin,loan_officer', 'group.member']);

        Route::post('/members/{member}/activate', [GroupMemberController::class, 'activate'])
            ->middleware(['role:admin,loan_officer', 'group.member']);

        Route::post('/members/{member}/assign-role', [GroupMemberController::class, 'assignRole'])
            ->middleware(['role:admin,loan_officer', 'group.member']);

        Route::post('/members/{member}/suspend', [GroupMemberController::class, 'suspend'])
            ->middleware(['role:admin,loan_officer', 'group.member']);

        Route::post('/members/{member}/reinstate', [GroupMemberController::class, 'reinstate'])
            ->middleware(['role:admin,loan_officer', 'group.member3']);

        Route::get('/members/{member}/savings-history', [GroupMemberController::class, 'savingHistory'])
            ->middleware('group.member');

        Route::get('/members/{member}/loan-history', [GroupMemberController::class, 'loanHistory'])
            ->middleware('group.member');

        Route::get('/training', [TrainingSessionController::class, 'index'])
            ->middleware(['role:admin,loan_officer', 'group.member']);

        Route::post('/training', [TrainingSessionController::class, 'store'])
            ->middleware(['role:admin,loan_officer', 'group.member']);

        Route::get('/training/{trainingSession}', [TrainingSessionController::class, 'show'])
            ->middleware(['role:admin,loan_officer', 'group.member']);

        Route::put('/training/{trainingSession}', [TrainingSessionController::class, 'update'])
            ->middleware(['role:admin,loan_officer', 'group.member']);

        Route::delete('/training/{trainingSession}', [TrainingSessionController::class, 'destroy']);

        Route::get('/meetings', [MeetingController::class, 'index'])
            ->middleware('group.member');

        Route::post('/meetings', [MeetingController::class, 'store'])
            ->middleware(['role:admin,loan_officer', 'group.member']);

        Route::get('/meetings/{meeting}', [MeetingController::class, 'show'])
            ->middleware('group.member');

        Route::put('/meetings/{meeting}', [MeetingController::class, 'update'])
            ->middleware(['role:admin,loan_officer', 'group.member']);

        Route::post('/meetings/{meeting}/close', [MeetingController::class, 'close'])
            ->middleware(['role:admin,loan_officer', 'group.member']);

        Route::post('/meetings/{meetings}/cancel', [MeetingController::class, 'cancel'])
            ->middleware('role:admin');

        Route::get('/meetings/{meeting}/disbursement-gate', [MeetingController::class, 'disbursementGate'])
            ->middleware('group.member');

        Route::get('/meetings/{meeting}/savings', [SavingController::class, 'index'])
            ->middleware('group.member');

        Route::post('/meetings/{meeting}/savings/{member}', [SavingController::class, 'record'])
            ->middleware(['role:admin,loan_officer,treasurer', 'group.member']);

        Route::put('/meetings/{meeting}/savings/{member}', [SavingController::class, 'update'])
            ->middleware(['role:admin,loan_officer,treasurer', 'group.member']);

        Route::post('/meetings/{meeting}/savings/{member}/absent', [SavingController::class, 'markAbsent'])
            ->middleware(['role:admin,loan_officer,treasurer', 'group.member']);

        Route::get('/savings/summary', [SavingController::class, 'groupSavingsSummary'])
            ->middleware('group.member');

        Route::get('/members/{member}/loan-qualification', [SavingController::class, 'checkLoanQualification'])
            ->middleware(['role:admin,loan_officer,chairperson,treasurer,secretary', 'group.member']);

        Route::get('/meetings/{meeting}/expenses', [ExpenseController::class, 'index'])
            ->middleware(['role:admin,loan_officer,chairperson,treasurer,secretary', 'group.member']);

        Route::post('/meetings/{meeting}/expenses', [ExpenseController::class, 'store'])
            ->middleware(['role:admin,treasurer', 'group.member']);

        Route::get('/meetings/{meeting}/expenses/{expense}', [ExpenseController::class, 'show'])
            ->middleware(['role:admin,loan_officer,chairperson,treasurer,secretary', 'group.member']);

        Route::put('/meetings/{meeting}/expenses/{expense}', [ExpenseController::class, 'update'])
            ->middleware(['role:admin,treasurer', 'group.member']);

        Route::delete('/meetings/{meeting}/expenses/{expense}', [ExpenseController::class, 'destroy'])
            ->middleware(['role:admin,treasurer', 'group.member']);

        Route::post('/meetings/{meeting}/expenses/{expense}/shares/{share}/pay', [ExpenseController::class, 'markSharePaid'])
            ->middleware(['role:admin,loan_officer,treasurer', 'group.member']);

        Route::get('/expenses/outstanding', [ExpenseController::class, 'outstandingShares'])
            ->middleware(['role:admin,loan_officer,chairperson,treasurer,secretary', 'group.member']);

        Route::post('/meetings/{meeting}/repayements', [LoanRepaymentController::class, 'store'])
            ->middleware(['role:admin,loan_officer,treasurer', 'group.member']);

        Route::get('/meetings/{meeting}/repayments', [LoanRepaymentController::class, 'meetingRepayments'])
            ->middleware(['role:admin,loan_officer,chairperson,treasurer,secretary', 'group.member']);

        Route::get('/loans/{loan}/repayments', [LoanRepaymentController::class, 'index'])
            ->middleware('group.member');

        Route::get('/repayments/summary', [LoanRepaymentController::class, 'groupRepaymentsSummary'])
            ->middleware(['role:admin,loan_officer,chairperson,treasurer,secretary', 'group.member']);

        Route::get('/arrears', [ArrearController::class, 'index'])
            ->middleware(['role:admin,loan_officer,chairperson,treasurer,secretary', 'group.member']);

        Route::get('/arrears/{arrear}', [ArrearController::class, 'show'])
            ->middleware(['role:admin,loan_officer,chairperson,treasurer,secretary', 'group.member']);

        Route::put('/arrears/{arrear}', [ArrearController::class, 'update'])
            ->middleware(['role:admin,loan_officer,treasurer', 'group.member']);

        Route::post('/arrears/{arrear}/clear', [ArrearController::class, 'clear'])
            ->middleware(['role:admin,loan_officer', 'group.member']);

        Route::get('/members/{member}/arrears', [ArrearController::class, 'memberArrears'])
            ->middleware(['role:admin,loan_officer,chairperson,treasurer,secretary', 'group.member']);

        Route::get('/withdrawals', [MemberWithdrawalController::class, 'index'])
            ->middleware(['role:admin,loan_officer,chairperson,treasurer,secretary', 'group.member']);

        Route::get('/withdrawals/{withdrawal}', [MemberWithdrawalController::class, 'show'])
            ->middleware(['role:admin,loan_officer,chairperson,treasurer,secretary', 'group.member']);

        Route::post('/members/{member}/withdrawa', [MemberWithdrawalController::class, 'initiate'])
            ->middleware(['role:admin,loan_officer,chairperson,treasurer,secretary', 'group.member']);

        Route::put('/withdrawals/{withdrawal}/checklist', [MemberWithdrawalController::class, 'updateChecklist'])
            ->middleware(['role:admin,loan_officer', 'group.member']);

        Route::post('/withdrawals/{withdrawal}/confirm-replacement', [MemberWithdrawalController::class, 'confirmReplacement'])
            ->middleware(['role:admin,loan_officer', 'group.member']);

        Route::post('/withdrawals/{withdrawal}/approve', [MemberWithdrawalController::class, 'approve'])
            ->middleware(['role:admin,loan_officer', 'group.member']);

        Route::post('/withdrawals/{withdrawal}/cancel', [MemberWithdrawalController::class, 'cancel'])
            ->middleware(['role:admin,loan_officer', 'group.member']);

        Route::post('/notifications/meeting-reminder', [NotificationController::class, 'sendMeetingReminder'])
            ->middleware(['role:admin,loan_officer', 'group.member']);
    });
});
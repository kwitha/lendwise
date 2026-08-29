import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiConstants {
  ApiConstants._();

  static String get baseUrl => dotenv.env['API_BASE_URL'] ?? 'http://192.168.1.100:8000/api';
  // ── Loan Approvals ─────────────────────────────────────────────
  static const String myApprovals = '/my-approvals';
  // ── Auth ───────────────────────────────────────────────────────
  static const String login      = '/auth/login';
  static const String me         = '/auth/me';
  static const String logout     = '/auth/logout';
  static const String logoutAll  = '/auth/logout-all';

  // ── Groups ─────────────────────────────────────────────────────
  static const String groups     = '/groups';
  static String group(int id)    => '/groups/$id';
  static String groupActivate(int id)  => '/groups/$id/activate';
  static String groupSuspend(int id)   => '/groups/$id/suspend';
  static String groupDissolve(int id)  => '/groups/$id/dissolve';

  // ── Members ───────────────────────────────────────────────────
  static String members(int groupId)  => '/groups/$groupId/members';
  static String member(int groupId, int memberId) =>
      '/groups/$groupId/members/$memberId';
  static String memberActivate(int groupId, int memberId) =>
      '/groups/$groupId/members/$memberId/activate';
  static String memberAssignRole(int groupId, int memberId) =>
      '/groups/$groupId/members/$memberId/assign-role';
  static String memberSavingsHistory(int groupId, int memberId) =>
      '/groups/$groupId/members/$memberId/savings-history';
  static String memberLoanHistory(int groupId, int memberId) =>
      '/groups/$groupId/members/$memberId/loan-history';

  // ── Training ──────────────────────────────────────────────────
  static String training(int groupId) => '/groups/$groupId/training';
  static String trainingSession(int groupId, int sessionId) =>
      '/groups/$groupId/training/$sessionId';

  // ── Meetings ──────────────────────────────────────────────────
  static String meetings(int groupId)   => '/groups/$groupId/meetings';
  static String meeting(int groupId, int meetingId) =>
      '/groups/$groupId/meetings/$meetingId';
  static String meetingClose(int groupId, int meetingId) =>
      '/groups/$groupId/meetings/$meetingId/close';
  static String disbursementGate(int groupId, int meetingId) =>
      '/groups/$groupId/meetings/$meetingId/disbursement-gate';

  // ── Savings ───────────────────────────────────────────────────
  static String savings(int groupId, int meetingId) =>
      '/groups/$groupId/meetings/$meetingId/savings';
  static String recordSaving(int groupId, int meetingId, int memberId) =>
      '/groups/$groupId/meetings/$meetingId/savings/$memberId';
  static String markAbsent(int groupId, int meetingId, int memberId) =>
      '/groups/$groupId/meetings/$meetingId/savings/$memberId/absent';
  static String savingsSummary(int groupId) =>
      '/groups/$groupId/savings/summary';

  // ── Expenses ──────────────────────────────────────────────────
  static String expenses(int groupId, int meetingId) =>
      '/groups/$groupId/meetings/$meetingId/expenses';
  static String expense(int groupId, int meetingId, int expenseId) =>
      '/groups/$groupId/meetings/$meetingId/expenses/$expenseId';
  static String markSharePaid(
          int groupId, int meetingId, int expenseId, int shareId) =>
      '/groups/$groupId/meetings/$meetingId/expenses/$expenseId/shares/$shareId/pay';
  static String outstandingShares(int groupId) =>
      '/groups/$groupId/expenses/outstanding';

  // ── Loans ─────────────────────────────────────────────────────
  static String loans(int groupId)      => '/groups/$groupId/loans';
  static String loan(int groupId, int loanId) =>
      '/groups/$groupId/loans/$loanId';
  static String disburseLoan(int groupId, int loanId) =>
      '/groups/$groupId/loans/$loanId/disburse';
  static String reapplyLoan(int groupId, int loanId) =>
      '/groups/$groupId/loans/$loanId/reapply';
  static String paymentSchedule(int groupId, int loanId) =>
      '/groups/$groupId/loans/$loanId/payment-schedule';
  static const String pendingDisbursement = '/admin/loans/pending-disbursement';

  // ── Loan Approvals ────────────────────────────────────────────
  static String loanApprovals(int groupId, int loanId) =>
      '/groups/$groupId/loans/$loanId/approvals';
  static String approveLoan(int groupId, int loanId) =>
      '/groups/$groupId/loans/$loanId/approve';

  // ── Repayments ────────────────────────────────────────────────
  static String repayments(int groupId, int meetingId) =>
      '/groups/$groupId/meetings/$meetingId/repayments';
  static String loanRepayments(int groupId, int loanId) =>
      '/groups/$groupId/loans/$loanId/repayments';
  static String repaymentSummary(int groupId) =>
      '/groups/$groupId/repayments/summary';

  // ── Arrears ───────────────────────────────────────────────────
  static String arrears(int groupId)   => '/groups/$groupId/arrears';
  static String arrear(int groupId, int arrearId) =>
      '/groups/$groupId/arrears/$arrearId';
  static String clearArrear(int groupId, int arrearId) =>
      '/groups/$groupId/arrears/$arrearId/clear';
  static const String systemWideArrears = '/arrears';

  // ── Withdrawals ───────────────────────────────────────────────
  static String withdrawals(int groupId) => '/groups/$groupId/withdrawals';
  static String withdrawal(int groupId, int withdrawalId) =>
      '/groups/$groupId/withdrawals/$withdrawalId';
  static String initiateWithdrawal(int groupId, int memberId) =>
      '/groups/$groupId/members/$memberId/withdraw';
  static String approveWithdrawal(int groupId, int withdrawalId) =>
      '/groups/$groupId/withdrawals/$withdrawalId/approve';

  // ── Notifications ─────────────────────────────────────────────
  static const String notifications     = '/notifications';
  static String notification(int id)    => '/notifications/$id';
  static const String notifDashboard    = '/admin/notifications/dashboard';
  static const String notifProcess      = '/admin/notifications/process';
  static const String notifSend         = '/admin/notifications/send';
  static String notifRetry(int id)      => '/admin/notifications/$id/retry';
  static String meetingReminder(int groupId) =>
      '/groups/$groupId/notifications/meeting-reminder';

  // ── Admin ─────────────────────────────────────────────────────
  static const String officers             = '/admin/officers';
  static String officer(int id)            => '/admin/officers/$id';
  static String deactivateOfficer(int id)  => '/admin/officers/$id/deactivate';
  static const String distributeGroups     = '/admin/officers/distribute-groups';
  static const String endLeave             = '/admin/officers/end-leave';
  static const String activeLeaves         = '/admin/officers/active-leaves';
}
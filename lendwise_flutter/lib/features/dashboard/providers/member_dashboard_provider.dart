import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/providers/dio_provider.dart';
import '../../../features/auth/providers/auth_provider.dart';
import '../../../core/constants/api_constants.dart';

class MemberDashboardData {
  final double totalSavings;
  final String? groupName;
  final int? groupId;
  final bool qualifiesCircle1;
  final bool qualifiesCircle2;
  final String? nextMeetingDate;
  final int pendingApprovals;
  final ActiveLoanItem? activeLoan;
  final int totalGroupMembers;
  final int membersWithLoans;
  final bool groupHasArrears;

  const MemberDashboardData({
    required this.totalSavings,
    this.groupName,
    this.groupId,
    required this.qualifiesCircle1,
    required this.qualifiesCircle2,
    this.nextMeetingDate,
    required this.pendingApprovals,
    this.activeLoan,
    required this.totalGroupMembers,
    required this.membersWithLoans,
    required this.groupHasArrears,
  });
}

class ActiveLoanItem {
  final int id;
  final String applicationNumber;
  final double amount;
  final double totalRepayable;
  final double weeklyInstallment;
  final double outstanding;
  final double totalPaid;
  final int durationWeeks;
  final int weeksCompleted;
  final String? nextDueDate;
  final String? endDate;

  const ActiveLoanItem({
    required this.id,
    required this.applicationNumber,
    required this.amount,
    required this.totalRepayable,
    required this.weeklyInstallment,
    required this.outstanding,
    required this.totalPaid,
    required this.durationWeeks,
    required this.weeksCompleted,
    this.nextDueDate,
    this.endDate,
  });
}

final memberDashboardProvider =
    FutureProvider<MemberDashboardData>((ref) async {
  final dio  = ref.watch(dioProvider);
  final user = ref.watch(currentUserProvider);

  if (user == null) throw Exception('Not logged in');

  // Get user's group
  final meResponse  = await dio.get(ApiConstants.me);
  final meData      = meResponse.data['user'];
  final groupMember = meData['group_member'];
  final groupId     = groupMember?['group_id'] as int?;
  final totalSavings= double.parse(
      groupMember?['total_savings']?.toString() ?? '0');
  final groupName   = groupMember?['group']?['name'] as String?;

  if (groupId == null) {
    return MemberDashboardData(
      totalSavings:      totalSavings,
      qualifiesCircle1:  totalSavings >= 500,
      qualifiesCircle2:  false,
      pendingApprovals:  0,
      totalGroupMembers: 0,
      membersWithLoans:  0,
      groupHasArrears:   false,
    );
  }

  // Fetch group loans and approvals in parallel
  final results = await Future.wait([
    dio.get(ApiConstants.loans(groupId)),
    dio.get('/my-approvals'),
    dio.get(ApiConstants.meetings(groupId)),
    dio.get(ApiConstants.group(groupId)),
  ]);

  final loansData    = results[0].data;
  final approvalsData= results[1].data;
  final meetingsData = results[2].data['meetings'];
  final groupData    = results[3].data['group'];

  // Find my active loan
  final membersWithLoansList = loansData['members_with_loans'] as List? ?? [];
  final myLoanData = membersWithLoansList.firstWhere(
    (m) => m['member_id'] == groupMember?['id'],
    orElse: () => null,
  );

  ActiveLoanItem? activeLoan;
  if (myLoanData != null && myLoanData['loan'] != null) {
    final l = myLoanData['loan'];
    final nextDue = l['next_due'] as Map<String, dynamic>?;
    activeLoan = ActiveLoanItem(
      id:                 l['id'] as int,
      applicationNumber:  l['application_number'] as String,
      amount:             double.parse(l['amount'].toString()),
      totalRepayable:     double.parse(l['total_repayable'].toString()),
      weeklyInstallment:  double.parse(l['weekly_installment'].toString()),
      outstanding:        double.parse(l['outstanding_balance'].toString()),
      totalPaid:          double.parse(l['total_paid']?.toString() ?? '0'),
      durationWeeks:      l['duration_weeks'] as int,
      weeksCompleted:     l['weeks_completed'] as int? ?? 0,
      nextDueDate:        nextDue?['due_date'] as String?,
      endDate:            l['end_date'] as String?,
    );
  }

  // Next meeting
  final meetings = meetingsData['data'] as List? ?? [];
  final nextMeeting = meetings.firstWhere(
    (m) => m['status'] == 'scheduled',
    orElse: () => null,
  );

  return MemberDashboardData(
    totalSavings:      totalSavings,
    groupName:         groupName,
    groupId:           groupId,
    qualifiesCircle1:  totalSavings >= 500,
    qualifiesCircle2:  totalSavings >= 600 &&
        (groupMember?['current_circle'] as int? ?? 1) >= 2,
    nextMeetingDate:   nextMeeting?['meeting_date'] as String?,
    pendingApprovals:  approvalsData['total'] as int? ?? 0,
    activeLoan:        activeLoan,
    totalGroupMembers: (loansData['members_with_loans'] as List? ?? []).length +
        (loansData['members_without_loans'] as List? ?? []).length,
    membersWithLoans:  (loansData['members_with_loans'] as List? ?? []).length,
    groupHasArrears:   groupData['has_arrears'] as bool? ?? false,
  );
});
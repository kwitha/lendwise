import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/providers/dio_provider.dart';
import '../../../data/models/group_model.dart';
import '../../../data/models/loan_model.dart';
import '../../../features/auth/providers/auth_provider.dart';
import '../../../core/constants/api_constants.dart';

class LeaderDashboardData {
  final GroupModel? group;
  final int totalMembers;
  final int activeLoans;
  final double totalSavings;
  final double totalOutstanding;
  final bool hasArrears;
  final String? nextMeetingDate;
  final int pendingApprovals;
  final List<MemberLoanItem> membersWithLoans;
  final List<MemberSavingsItem> membersWithoutLoans;

  const LeaderDashboardData({
    this.group,
    required this.totalMembers,
    required this.activeLoans,
    required this.totalSavings,
    required this.totalOutstanding,
    required this.hasArrears,
    this.nextMeetingDate,
    required this.pendingApprovals,
    required this.membersWithLoans,
    required this.membersWithoutLoans,
  });
}

class MemberLoanItem {
  final int memberId;
  final String memberName;
  final String groupRole;
  final LoanModel? loan;

  const MemberLoanItem({
    required this.memberId,
    required this.memberName,
    required this.groupRole,
    this.loan,
  });
}

class MemberSavingsItem {
  final int memberId;
  final String memberName;
  final String groupRole;
  final double totalSavings;
  final bool qualifiesCircle1;
  final bool qualifiesCircle2;

  const MemberSavingsItem({
    required this.memberId,
    required this.memberName,
    required this.groupRole,
    required this.totalSavings,
    required this.qualifiesCircle1,
    required this.qualifiesCircle2,
  });
}

final leaderDashboardProvider =
    FutureProvider<LeaderDashboardData>((ref) async {
  final dio  = ref.watch(dioProvider);
  final user = ref.watch(currentUserProvider);

  if (user == null) throw Exception('Not logged in');

  // Get user's group via /auth/me
  final meResponse = await dio.get(ApiConstants.me);
  final meData     = meResponse.data['user'];
  final groupMember= meData['group_member'];
  final groupId    = groupMember?['group_id'] as int?;

  if (groupId == null) throw Exception('No group found');

  // Fetch group loans and approvals in parallel
  final results = await Future.wait([
    dio.get(ApiConstants.group(groupId)),
    dio.get(ApiConstants.loans(groupId)),
    dio.get('/my-approvals'),
    dio.get(ApiConstants.meetings(groupId)),
  ]);

  final groupData    = results[0].data['group'];
  final loansData    = results[1].data;
  final approvalsData= results[2].data;
  final meetingsData = results[3].data['meetings'];

  final group = GroupModel.fromJson(groupData);

  // Parse members with/without loans
  final withLoans = (loansData['members_with_loans'] as List? ?? [])
      .map((m) => MemberLoanItem(
            memberId:   m['member_id'] as int,
            memberName: m['member_name'] as String,
            groupRole:  m['group_role'] as String,
            loan:       m['loan'] != null
                ? LoanModel.fromJson(m['loan'])
                : null,
          ))
      .toList();

  final withoutLoans = (loansData['members_without_loans'] as List? ?? [])
      .map((m) => MemberSavingsItem(
            memberId:         m['member_id'] as int,
            memberName:       m['member_name'] as String,
            groupRole:        m['group_role'] as String,
            totalSavings:     double.parse(
                m['total_savings']?.toString() ?? '0'),
            qualifiesCircle1: m['qualifies_circle1'] as bool? ?? false,
            qualifiesCircle2: m['qualifies_circle2'] as bool? ?? false,
          ))
      .toList();

  // Next meeting
  final meetings = meetingsData['data'] as List? ?? [];
  final nextMeeting = meetings.firstWhere(
    (m) => m['status'] == 'scheduled',
    orElse: () => null,
  );

  return LeaderDashboardData(
    group:               group,
    totalMembers:        withLoans.length + withoutLoans.length,
    activeLoans:         withLoans.length,
    totalSavings:        loansData['financial_summary']?['total_collected'] != null
        ? double.parse(loansData['financial_summary']['total_collected'].toString())
        : 0,
    totalOutstanding:    loansData['financial_summary']?['total_outstanding'] != null
        ? double.parse(loansData['financial_summary']['total_outstanding'].toString())
        : 0,
    hasArrears:          group.hasArrears,
    nextMeetingDate:     nextMeeting?['meeting_date'] as String?,
    pendingApprovals:    approvalsData['total'] as int? ?? 0,
    membersWithLoans:    withLoans,
    membersWithoutLoans: withoutLoans,
  );
});
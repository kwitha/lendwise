import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/providers/dio_provider.dart';
import '../../../core/constants/api_constants.dart';

// ── Data Models ───────────────────────────────────────────────────

class AdminDashboardData {
  final int totalGroups;
  final int activeGroups;
  final int totalMembers;
  final int activeMembers;
  final int activeLoans;
  final int pendingLoans;
  final double totalOutstanding;
  final double totalDisbursed;
  final double totalCollected;
  final int groupsWithArrears;
  final int totalOfficers;
  final List<PendingDisbursementItem> pendingDisbursements;
  final List<OfficerSummaryItem> officers;

  const AdminDashboardData({
    required this.totalGroups,
    required this.activeGroups,
    required this.totalMembers,
    required this.activeMembers,
    required this.activeLoans,
    required this.pendingLoans,
    required this.totalOutstanding,
    required this.totalDisbursed,
    required this.totalCollected,
    required this.groupsWithArrears,
    required this.totalOfficers,
    required this.pendingDisbursements,
    required this.officers,
  });
}

class PendingDisbursementItem {
  final int id;
  final String applicationNumber;
  final String memberName;
  final String groupName;
  final int circle;
  final double amount;
  final double totalRepayable;
  final String? mpesaNumber;
  final double? hoursRemaining;
  final bool expiringSoon;

  const PendingDisbursementItem({
    required this.id,
    required this.applicationNumber,
    required this.memberName,
    required this.groupName,
    required this.circle,
    required this.amount,
    required this.totalRepayable,
    this.mpesaNumber,
    this.hoursRemaining,
    required this.expiringSoon,
  });

  factory PendingDisbursementItem.fromJson(Map<String, dynamic> json) {
    return PendingDisbursementItem(
      id: json['id'] as int,
      applicationNumber: json['application_number'] as String,
      memberName: json['member_name'] as String,
      groupName: json['group_name'] as String,
      circle: json['circle'] as int,
      amount: double.parse(json['amount'].toString()),
      totalRepayable: double.parse(json['total_repayable'].toString()),
      mpesaNumber: json['mpesa_number'] as String?,
      hoursRemaining: json['hours_remaining'] != null
          ? double.parse(json['hours_remaining'].toString())
          : null,
      expiringSoon: json['expiring_soon'] as bool? ?? false,
    );
  }
}

class OfficerSummaryItem {
  final int id;
  final String name;
  final int groupsCount;
  final int activeLoans;

  const OfficerSummaryItem({
    required this.id,
    required this.name,
    required this.groupsCount,
    required this.activeLoans,
  });

  factory OfficerSummaryItem.fromJson(Map<String, dynamic> json) {
    return OfficerSummaryItem(
      id: json['id'] as int,
      name: json['name'] as String,
      groupsCount: json['groups_count'] as int? ?? 0,
      activeLoans: json['active_loans'] as int? ?? 0,
    );
  }
}

final adminDashboardProvider =
FutureProvider<AdminDashboardData>((ref) async {
  final dio = ref.watch(dioProvider);

  final results = await Future.wait([
    dio.get('/groups'),
    dio.get('/admin/loans/pending-disbursement'),
    dio.get('/officers'),
    dio.get('/admin/arrears'),
  ]);

  final groupsData = results[0].data;
  final disbursementsData = results[1].data;
  final officersData = results[2].data;
  final arrearsData = results[3].data;

  final groups = (groupsData['groups'] as List)
      .map((g) => g as Map<String, dynamic>)
      .toList();

  final disbursements =
  (disbursementsData['pending_disbursements'] as List)
      .map((d) => PendingDisbursementItem.fromJson(d))
      .toList();

  final officers = (officersData['officers'] as List? ?? [])
      .map((o) => OfficerSummaryItem.fromJson(o))
      .toList();

  final openArrears = arrearsData['open_arrears'] as List? ?? [];

  final activeGroups =
      groups.where((g) => g['status'] == 'active').length;

  return AdminDashboardData(
    totalGroups: groups.length,
    activeGroups: activeGroups,
    totalMembers: groups.fold(
      0,
          (sum, g) => sum + (g['members_count'] as int? ?? 0),
    ),
    activeMembers: groups.fold(
      0,
          (sum, g) => sum + (g['members_count'] as int? ?? 0),
    ),
    activeLoans: disbursements.length,
    pendingLoans: disbursements.length,
    totalOutstanding: disbursements.fold(
      0.0,
          (sum, d) => sum + d.totalRepayable,
    ),
    totalDisbursed: disbursements.fold(
      0.0,
          (sum, d) => sum + d.amount,
    ),
    totalCollected: 0,
    groupsWithArrears: openArrears.length,
    totalOfficers: officers.length,
    pendingDisbursements: disbursements.take(5).toList(),
    officers: officers,
  );
});
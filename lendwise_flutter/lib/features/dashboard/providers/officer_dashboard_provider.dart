import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/providers/dio_provider.dart';
import '../../../core/constants/api_constants.dart';

class OfficerDashboardData {
  final int totalGroups;
  final int activeGroups;
  final int totalMembers;
  final int activeLoans;
  final int pendingApprovals;
  final int groupsWithArrears;
  final List<GroupSummaryItem> groups;
  final List<TodayMeetingItem> todayMeetings;

  const OfficerDashboardData({
    required this.totalGroups,
    required this.activeGroups,
    required this.totalMembers,
    required this.activeLoans,
    required this.pendingApprovals,
    required this.groupsWithArrears,
    required this.groups,
    required this.todayMeetings,
  });
}

class GroupSummaryItem {
  final int id;
  final String name;
  final String status;
  final String meetingDay;
  final String? meetingTime;
  final int memberCount;
  final bool hasArrears;

  const GroupSummaryItem({
    required this.id,
    required this.name,
    required this.status,
    required this.meetingDay,
    this.meetingTime,
    required this.memberCount,
    required this.hasArrears,
  });

  factory GroupSummaryItem.fromJson(Map<String, dynamic> json) {
    return GroupSummaryItem(
      id:          json['id'] as int,
      name:        json['name'] as String,
      status:      json['status'] as String,
      meetingDay:  json['meeting_day'] as String,
      meetingTime: json['meeting_time'] as String?,
      memberCount: json['members_count'] as int? ?? 0,
      hasArrears:  json['has_arrears'] as bool? ?? false,
    );
  }
}

class TodayMeetingItem {
  final int id;
  final String groupName;
  final String? meetingTime;
  final String status;

  const TodayMeetingItem({
    required this.id,
    required this.groupName,
    this.meetingTime,
    required this.status,
  });
}

final officerDashboardProvider =
    FutureProvider<OfficerDashboardData>((ref) async {
  final dio = ref.watch(dioProvider);

  final results = await Future.wait([
    dio.get(ApiConstants.groups),
    dio.get('/my-approvals'),
  ]);

  final groupsData   = results[0].data;
  final approvalsData= results[1].data;

  final groups = (groupsData['groups'] as List)
      .map((g) => GroupSummaryItem.fromJson(g))
      .toList();

  final today     = DateTime.now();
  final todayName = [
    'monday', 'tuesday', 'wednesday',
    'thursday', 'friday', 'saturday', 'sunday',
  ][today.weekday - 1];

  final todayMeetings = groups
      .where((g) => g.meetingDay == todayName)
      .map((g) => TodayMeetingItem(
            id:          g.id,
            groupName:   g.name,
            meetingTime: g.meetingTime,
            status:      'scheduled',
          ))
      .toList();

  final pendingCount =
      approvalsData['total'] as int? ?? 0;

  return OfficerDashboardData(
    totalGroups:       groups.length,
    activeGroups:      groups.where((g) => g.status == 'active').length,
    totalMembers:      groups.fold(0, (s, g) => s + g.memberCount),
    activeLoans:       0,
    pendingApprovals:  pendingCount,
    groupsWithArrears: groups.where((g) => g.hasArrears).length,
    groups:            groups,
    todayMeetings:     todayMeetings,
  );
});
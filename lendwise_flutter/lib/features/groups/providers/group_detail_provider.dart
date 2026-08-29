import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/providers/dio_provider.dart';
import '../../../data/models/group_model.dart';
import '../../../core/constants/api_constants.dart';

class GroupDetailData {
  final GroupModel group;
  final Map<String, dynamic>? summary;
  final List<Map<String, dynamic>> trainingSessions;
  final List<Map<String, dynamic>> recentMeetings;

  const GroupDetailData({
    required this.group,
    this.summary,
    required this.trainingSessions,
    required this.recentMeetings,
  });
}

final groupDetailProvider =
    FutureProvider.family<GroupDetailData, int>((ref, groupId) async {
  final dio = ref.watch(dioProvider);

  final results = await Future.wait([
    dio.get(ApiConstants.group(groupId)),
    dio.get(ApiConstants.training(groupId)),
    dio.get(ApiConstants.meetings(groupId)),
  ]);

  final groupData    = results[0].data;
  final trainingData = results[1].data;
  final meetingsData = results[2].data;

  final group    = GroupModel.fromJson(groupData['group']);
  final summary  = groupData['summary'] as Map<String, dynamic>?;

  final sessions = (trainingData['training_sessions'] as List? ?? [])
      .map((s) => s as Map<String, dynamic>)
      .toList();

  final meetings = ((meetingsData['meetings']?['data'] ?? []) as List)
      .take(5)
      .map((m) => m as Map<String, dynamic>)
      .toList();

  return GroupDetailData(
    group:            group,
    summary:          summary,
    trainingSessions: sessions,
    recentMeetings:   meetings,
  );
});
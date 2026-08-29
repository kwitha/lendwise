import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/providers/dio_provider.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/errors/app_exception.dart';

// ── Meeting Model ─────────────────────────────────────────────────
class MeetingModel {
  final int id;
  final int groupId;
  final String meetingDate;
  final int meetingNumber;
  final String status;
  final bool disbursementAllowed;
  final double totalSavingsCollected;
  final double totalRepaymentsCollected;
  final double totalExpenses;
  final String? minutes;
  final String? startedAt;
  final String? closedAt;

  const MeetingModel({
    required this.id,
    required this.groupId,
    required this.meetingDate,
    required this.meetingNumber,
    required this.status,
    required this.disbursementAllowed,
    required this.totalSavingsCollected,
    required this.totalRepaymentsCollected,
    required this.totalExpenses,
    this.minutes,
    this.startedAt,
    this.closedAt,
  });

  factory MeetingModel.fromJson(Map<String, dynamic> json) {
    return MeetingModel(
      id:                          json['id'] as int,
      groupId:                     json['group_id'] as int? ?? 0,
      meetingDate:                 json['meeting_date'] as String,
      meetingNumber:               json['meeting_number'] as int,
      status:                      json['status'] as String,
      disbursementAllowed:         json['disbursement_allowed'] as bool? ?? false,
      totalSavingsCollected:       double.parse(
          json['total_savings_collected']?.toString() ?? '0'),
      totalRepaymentsCollected:    double.parse(
          json['total_repayments_collected']?.toString() ?? '0'),
      totalExpenses:               double.parse(
          json['total_expenses']?.toString() ?? '0'),
      minutes:                     json['minutes'] as String?,
      startedAt:                   json['started_at'] as String?,
      closedAt:                    json['closed_at'] as String?,
    );
  }

  bool get isInProgress => status == 'in_progress';
  bool get isCompleted  => status == 'completed';
  bool get isScheduled  => status == 'scheduled';
  bool get isCancelled  => status == 'cancelled';
}

// ── Saving Model ──────────────────────────────────────────────────
class SavingModel {
  final int id;
  final int memberId;
  final String memberName;
  final String groupRole;
  final double amount;
  final bool isPresent;
  final double runningBalance;

  const SavingModel({
    required this.id,
    required this.memberId,
    required this.memberName,
    required this.groupRole,
    required this.amount,
    required this.isPresent,
    required this.runningBalance,
  });

  factory SavingModel.fromJson(Map<String, dynamic> json) {
    return SavingModel(
      id:             json['id'] as int,
      memberId:       json['member_id'] as int,
      memberName:     json['member_name'] as String,
      groupRole:      json['group_role'] as String,
      amount:         double.parse(json['amount_saved']?.toString() ?? '0'),
      isPresent:      json['is_present'] as bool? ?? false,
      runningBalance: double.parse(
          json['running_balance']?.toString() ?? '0'),
    );
  }
}

// ── Meeting Detail Data ───────────────────────────────────────────
class MeetingDetailData {
  final MeetingModel meeting;
  final List<SavingModel> savings;
  final bool allMembersSaved;
  final List<Map<String, dynamic>> savedMembers;
  final List<Map<String, dynamic>> pendingMembers;
  final List<Map<String, dynamic>> expenses;
  final List<Map<String, dynamic>> repayments;

  const MeetingDetailData({
    required this.meeting,
    required this.savings,
    required this.allMembersSaved,
    required this.savedMembers,
    required this.pendingMembers,
    required this.expenses,
    required this.repayments,
  });
}

// ── Providers ─────────────────────────────────────────────────────

final meetingsProvider =
    FutureProvider.family<List<MeetingModel>, int>((ref, groupId) async {
  final dio      = ref.watch(dioProvider);
  final response = await dio.get(ApiConstants.meetings(groupId));
  final data     = response.data['meetings'];
  final list     = (data is Map ? data['data'] : data) as List? ?? [];
  return list.map((m) => MeetingModel.fromJson(m)).toList();
});

final meetingDetailProvider =
    FutureProvider.family<MeetingDetailData,
        ({int groupId, int meetingId})>((ref, args) async {
  final dio = ref.watch(dioProvider);

  final results = await Future.wait([
    dio.get(ApiConstants.meeting(args.groupId, args.meetingId)),
    dio.get(ApiConstants.savings(args.groupId, args.meetingId)),
    dio.get(ApiConstants.disbursementGate(args.groupId, args.meetingId)),
    dio.get(ApiConstants.expenses(args.groupId, args.meetingId)),
    dio.get(ApiConstants.repayments(args.groupId, args.meetingId)),
  ]);

  final meetingData = results[0].data['meeting'];
  final savingsData = results[1].data;
  final gateData    = results[2].data;
  final expenseData = results[3].data['expenses'] as List? ?? [];
  final repayData   = results[4].data['repayments'] as List? ?? [];

  final savings = (savingsData['savings'] as List? ?? [])
      .map((s) => SavingModel.fromJson(s))
      .toList();

  return MeetingDetailData(
    meeting:         MeetingModel.fromJson(meetingData),
    savings:         savings,
    allMembersSaved: gateData['disbursement_allowed'] as bool? ?? false,
    savedMembers:    (gateData['saved_members'] as List? ?? [])
        .map((m) => m as Map<String, dynamic>)
        .toList(),
    pendingMembers:  (gateData['pending_members'] as List? ?? [])
        .map((m) => m as Map<String, dynamic>)
        .toList(),
    expenses:        expenseData
        .map((e) => e as Map<String, dynamic>)
        .toList(),
    repayments:      repayData
        .map((r) => r as Map<String, dynamic>)
        .toList(),
  );
});

// ── Meeting Actions ───────────────────────────────────────────────
class MeetingActionsState {
  final bool isLoading;
  final String? error;

  const MeetingActionsState({this.isLoading = false, this.error});

  MeetingActionsState copyWith({
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) =>
      MeetingActionsState(
        isLoading: isLoading ?? this.isLoading,
        error: clearError ? null : error ?? this.error,
      );
}

class MeetingActionsNotifier extends StateNotifier<MeetingActionsState> {
  final Ref _ref;

  MeetingActionsNotifier(this._ref) : super(const MeetingActionsState());

  Future<bool> openMeeting(int groupId, String meetingDate) =>
      _doAction(() async {
        final dio = _ref.read(dioProvider);
        await dio.post(
          ApiConstants.meetings(groupId),
          data: {'meeting_date': meetingDate},
        );
        _ref.invalidate(meetingsProvider(groupId));
      });

  Future<bool> closeMeeting(
      int groupId, int meetingId, String minutes) =>
      _doAction(() async {
        final dio = _ref.read(dioProvider);
        await dio.post(
          ApiConstants.meetingClose(groupId, meetingId),
          data: {'minutes': minutes},
        );
        _ref.invalidate(meetingsProvider(groupId));
        _ref.invalidate(meetingDetailProvider(
          (groupId: groupId, meetingId: meetingId),
        ));
      });

  Future<bool> recordSaving(
      int groupId, int meetingId, int memberId, double amount) =>
      _doAction(() async {
        final dio = _ref.read(dioProvider);
        await dio.post(
          ApiConstants.recordSaving(groupId, meetingId, memberId),
          data: {'amount': amount},
        );
        _ref.invalidate(meetingDetailProvider(
          (groupId: groupId, meetingId: meetingId),
        ));
      });

  Future<bool> markAbsent(
      int groupId, int meetingId, int memberId) =>
      _doAction(() async {
        final dio = _ref.read(dioProvider);
        await dio.post(
          ApiConstants.markAbsent(groupId, meetingId, memberId),
        );
        _ref.invalidate(meetingDetailProvider(
          (groupId: groupId, meetingId: meetingId),
        ));
      });

  Future<bool> _doAction(Future<void> Function() action) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await action();
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: extractException(e).message,
      );
      return false;
    }
  }
}

final meetingActionsProvider =
    StateNotifierProvider<MeetingActionsNotifier, MeetingActionsState>(
        (ref) => MeetingActionsNotifier(ref));
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/providers/dio_provider.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/errors/app_exception.dart';

// ── Arrear Model ──────────────────────────────────────────────────
class ArrearModel {
  final int id;
  final String memberName;
  final String applicationNumber;
  final int circle;
  final double loanAmount;
  final String meetingDate;
  final int meetingNumber;
  final int weekNumber;
  final String dueDate;
  final double amountDue;
  final double arrearAmount;
  final double amountRecovered;
  final double outstanding;
  final String recoveryMethod;
  final String status;
  final String? clearedAt;
  final String? notes;
  final String createdAt;

  const ArrearModel({
    required this.id,
    required this.memberName,
    required this.applicationNumber,
    required this.circle,
    required this.loanAmount,
    required this.meetingDate,
    required this.meetingNumber,
    required this.weekNumber,
    required this.dueDate,
    required this.amountDue,
    required this.arrearAmount,
    required this.amountRecovered,
    required this.outstanding,
    required this.recoveryMethod,
    required this.status,
    this.clearedAt,
    this.notes,
    required this.createdAt,
  });

  factory ArrearModel.fromJson(Map<String, dynamic> json) {
    return ArrearModel(
      id:               json['id'] as int,
      memberName:       json['member_name'] as String,
      applicationNumber: json['application_number'] as String,
      circle:           json['circle'] as int,
      loanAmount:       double.parse(
          json['loan_amount']?.toString() ?? '0'),
      meetingDate:      json['meeting_date'] as String,
      meetingNumber:    json['meeting_number'] as int,
      weekNumber:       json['week_number'] as int,
      dueDate:          json['due_date'] as String,
      amountDue:        double.parse(
          json['amount_due']?.toString() ?? '0'),
      arrearAmount:     double.parse(
          json['arrear_amount']?.toString() ?? '0'),
      amountRecovered:  double.parse(
          json['amount_recovered']?.toString() ?? '0'),
      outstanding:      double.parse(
          json['outstanding']?.toString() ?? '0'),
      recoveryMethod:   json['recovery_method'] as String,
      status:           json['status'] as String,
      clearedAt:        json['cleared_at'] as String?,
      notes:            json['notes'] as String?,
      createdAt:        json['created_at'] as String,
    );
  }

  bool get isOpen    => status == 'open';
  bool get isCleared => status == 'cleared';

  String get recoveryMethodLabel => switch (recoveryMethod) {
    'group_cover' => 'Group Cover',
    'collateral'  => 'Collateral',
    'self'        => 'Self Payment',
    _             => 'Pending',
  };
}

// ── Group Arrears Summary ─────────────────────────────────────────
class GroupArrearsData {
  final List<ArrearModel> arrears;
  final int openCount;
  final int clearedCount;
  final double totalOpenAmount;
  final double totalClearedAmount;
  final bool groupSuspended;

  const GroupArrearsData({
    required this.arrears,
    required this.openCount,
    required this.clearedCount,
    required this.totalOpenAmount,
    required this.totalClearedAmount,
    required this.groupSuspended,
  });
}

// ── Providers ─────────────────────────────────────────────────────
final groupArrearsProvider =
    FutureProvider.family<GroupArrearsData, int>((ref, groupId) async {
  final dio      = ref.watch(dioProvider);
  final response = await dio.get(ApiConstants.arrears(groupId));

  final data    = response.data;
  final list    = (data['arrears'] as List? ?? [])
      .map((a) => ArrearModel.fromJson(a))
      .toList();
  final summary = data['summary'] as Map<String, dynamic>? ?? {};

  return GroupArrearsData(
    arrears:            list,
    openCount:          summary['open_arrears'] as int? ?? 0,
    clearedCount:       summary['cleared_arrears'] as int? ?? 0,
    totalOpenAmount:    double.parse(
        summary['total_open_amount']?.toString() ?? '0'),
    totalClearedAmount: double.parse(
        summary['total_cleared_amount']?.toString() ?? '0'),
    groupSuspended:     summary['group_suspended'] as bool? ?? false,
  );
});

// ── Single Arrear ─────────────────────────────────────────────────
final arrearDetailProvider =
    FutureProvider.family<ArrearModel,
        ({int groupId, int arrearId})>((ref, args) async {
  final dio      = ref.watch(dioProvider);
  final response = await dio.get(
    ApiConstants.arrear(args.groupId, args.arrearId),
  );
  return ArrearModel.fromJson(response.data['arrear']);
});

// ── System Wide Arrears (Admin + Officer) ─────────────────────────
class SystemArrearsData {
  final List<GroupArrearsSummary> groups;
  final int totalGroupsAffected;
  final double totalOutstanding;

  const SystemArrearsData({
    required this.groups,
    required this.totalGroupsAffected,
    required this.totalOutstanding,
  });
}

class GroupArrearsSummary {
  final int groupId;
  final String groupName;
  final String loanOfficer;
  final int totalArrears;
  final double totalOutstanding;
  final List<ArrearModel> arrears;

  const GroupArrearsSummary({
    required this.groupId,
    required this.groupName,
    required this.loanOfficer,
    required this.totalArrears,
    required this.totalOutstanding,
    required this.arrears,
  });

  factory GroupArrearsSummary.fromJson(Map<String, dynamic> json) {
    return GroupArrearsSummary(
      groupId:          json['group_id'] as int,
      groupName:        json['group_name'] as String,
      loanOfficer:      json['loan_officer'] as String,
      totalArrears:     json['total_arrears'] as int,
      totalOutstanding: double.parse(
          json['total_outstanding']?.toString() ?? '0'),
      arrears:          (json['arrears'] as List? ?? [])
          .map((a) => ArrearModel.fromJson(a))
          .toList(),
    );
  }
}

final systemArrearsProvider =
    FutureProvider<SystemArrearsData>((ref) async {
  final dio      = ref.watch(dioProvider);
  final response = await dio.get(ApiConstants.systemWideArrears);

  final data   = response.data;
  final groups = (data['open_arrears'] as List? ?? [])
      .map((g) => GroupArrearsSummary.fromJson(g))
      .toList();

  return SystemArrearsData(
    groups:              groups,
    totalGroupsAffected: data['total_groups_affected'] as int? ?? 0,
    totalOutstanding:    double.parse(
        data['total_outstanding_kes']?.toString() ?? '0'),
  );
});

// ── Arrear Actions ────────────────────────────────────────────────
class ArrearActionsState {
  final bool isLoading;
  final String? error;

  const ArrearActionsState({this.isLoading = false, this.error});

  ArrearActionsState copyWith({
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) =>
      ArrearActionsState(
        isLoading: isLoading ?? this.isLoading,
        error:     clearError ? null : error ?? this.error,
      );
}

class ArrearActionsNotifier extends StateNotifier<ArrearActionsState> {
  final Ref _ref;

  ArrearActionsNotifier(this._ref) : super(const ArrearActionsState());

  Future<bool> updateRecovery({
    required int groupId,
    required int arrearId,
    required String recoveryMethod,
    required double amountRecovered,
    String? notes,
  }) =>
      _doAction(() async {
        final dio = _ref.read(dioProvider);
        await dio.put(
          ApiConstants.arrear(groupId, arrearId),
          data: {
            'recovery_method':  recoveryMethod,
            'amount_recovered': amountRecovered,
            if (notes != null) 'notes': notes,
          },
        );
        _ref.invalidate(groupArrearsProvider(groupId));
        _ref.invalidate(arrearDetailProvider(
          (groupId: groupId, arrearId: arrearId),
        ));
      });

  Future<bool> clearArrear({
    required int groupId,
    required int arrearId,
    required String recoveryMethod,
    String? notes,
  }) =>
      _doAction(() async {
        final dio = _ref.read(dioProvider);
        await dio.post(
          ApiConstants.clearArrear(groupId, arrearId),
          data: {
            'recovery_method': recoveryMethod,
            if (notes != null) 'notes': notes,
          },
        );
        _ref.invalidate(groupArrearsProvider(groupId));
        _ref.invalidate(systemArrearsProvider);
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
        error:     extractException(e).message,
      );
      return false;
    }
  }
}

final arrearActionsProvider =
    StateNotifierProvider<ArrearActionsNotifier, ArrearActionsState>(
        (ref) => ArrearActionsNotifier(ref));
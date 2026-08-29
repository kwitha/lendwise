import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/providers/dio_provider.dart';
import '../../../data/models/group_model.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/errors/app_exception.dart';
import 'group_detail_provider.dart';

// ── Groups List ───────────────────────────────────────────────────
final groupsProvider = FutureProvider<List<GroupModel>>((ref) async {
  final dio      = ref.watch(dioProvider);
  final response = await dio.get(ApiConstants.groups);
  final list     = response.data['groups'] as List;
  return list.map((g) => GroupModel.fromJson(g)).toList();
});

//

// ── Create Group State ────────────────────────────────────────────
class CreateGroupState {
  final bool isLoading;
  final String? error;
  final bool success;

  const CreateGroupState({
    this.isLoading = false,
    this.error,
    this.success = false,
  });

  CreateGroupState copyWith({
    bool? isLoading,
    String? error,
    bool? success,
    bool clearError = false,
  }) {
    return CreateGroupState(
      isLoading: isLoading ?? this.isLoading,
      error:     clearError ? null : error ?? this.error,
      success:   success ?? this.success,
    );
  }
}

class CreateGroupNotifier extends StateNotifier<CreateGroupState> {
  final Ref _ref;

  CreateGroupNotifier(this._ref) : super(const CreateGroupState());

  Future<bool> createGroup({
    required String name,
    required String meetingDay,
    String? meetingTime,
    String? meetingVenue,
    int? loanOfficerId,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final dio = _ref.read(dioProvider);
      await dio.post(ApiConstants.groups, data: {
        'name'            : name,
        'meeting_day'     : meetingDay,
        'meeting_time'    : meetingTime,
        'meeting_venue'   : meetingVenue,
        if (loanOfficerId != null) 'loan_officer_id': loanOfficerId,
      });

      _ref.invalidate(groupsProvider);
      state = state.copyWith(isLoading: false, success: true);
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

final createGroupProvider =
    StateNotifierProvider<CreateGroupNotifier, CreateGroupState>((ref) {
  return CreateGroupNotifier(ref);
});

// ── Group Actions ─────────────────────────────────────────────────
class GroupActionsNotifier extends StateNotifier<AsyncValue<void>> {
  final Ref _ref;

  GroupActionsNotifier(this._ref) : super(const AsyncValue.data(null));

  Future<bool> activateGroup(int groupId) async {
    state = const AsyncValue.loading();
    try {
      final dio = _ref.read(dioProvider);
      await dio.post(ApiConstants.groupActivate(groupId));
      _ref.invalidate(groupsProvider);
      _ref.invalidate(groupDetailProvider(groupId));
      state = const AsyncValue.data(null);
      return true;
    } catch (e) {
      state = AsyncValue.error(extractException(e), StackTrace.current);
      return false;
    }
  }

  Future<bool> suspendGroup(int groupId) async {
    state = const AsyncValue.loading();
    try {
      final dio = _ref.read(dioProvider);
      await dio.post(ApiConstants.groupSuspend(groupId));
      _ref.invalidate(groupsProvider);
      _ref.invalidate(groupDetailProvider(groupId));
      state = const AsyncValue.data(null);
      return true;
    } catch (e) {
      state = AsyncValue.error(extractException(e), StackTrace.current);
      return false;
    }
  }

  Future<bool> dissolveGroup(int groupId) async {
    state = const AsyncValue.loading();
    try {
      final dio = _ref.read(dioProvider);
      await dio.post(ApiConstants.groupDissolve(groupId));
      _ref.invalidate(groupsProvider);
      state = const AsyncValue.data(null);
      return true;
    } catch (e) {
      state = AsyncValue.error(extractException(e), StackTrace.current);
      return false;
    }
  }
}

final groupActionsProvider =
    StateNotifierProvider<GroupActionsNotifier, AsyncValue<void>>((ref) {
  return GroupActionsNotifier(ref);
});
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/providers/dio_provider.dart';
import '../../../core/errors/app_exception.dart';

class ChangePasswordState {
  final bool isLoading;
  final String? error;
  final bool success;

  const ChangePasswordState({
    this.isLoading = false,
    this.error,
    this.success = false,
  });

  ChangePasswordState copyWith({
    bool? isLoading,
    String? error,
    bool? success,
    bool clearError = false,
  }) =>
      ChangePasswordState(
        isLoading: isLoading ?? this.isLoading,
        error:     clearError ? null : error ?? this.error,
        success:   success ?? this.success,
      );
}

class ChangePasswordNotifier extends StateNotifier<ChangePasswordState> {
  final Ref _ref;

  ChangePasswordNotifier(this._ref) : super(const ChangePasswordState());

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final dio = _ref.read(dioProvider);
      await dio.post('/auth/change-password', data: {
        'current_password':      currentPassword,
        'password':              newPassword,
        'password_confirmation': confirmPassword,
      });
      state = state.copyWith(isLoading: false, success: true);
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

final changePasswordProvider =
    StateNotifierProvider<ChangePasswordNotifier, ChangePasswordState>(
        (ref) => ChangePasswordNotifier(ref));
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/user_model.dart';
import '../../../data/providers/dio_provider.dart';
import '../../../data/repositories/auth_repository.dart';
import 'package:flutter/foundation.dart';

// ── Repository provider ───────────────────────────────────────────
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(dioProvider));
});

// ── Auth state ────────────────────────────────────────────────────
class AuthState {
  final UserModel? user;
  final bool isLoading;
  final bool isInitialized;
  final String? error;

  const AuthState({
    this.user,
    this.isLoading = false,
    this.isInitialized = false,
    this.error,
  });

  bool get isLoggedIn => user != null;

  AuthState copyWith({
    UserModel? user,
    bool? isLoading,
    bool? isInitialized,
    String? error,
    bool clearUser = false,
    bool clearError = false,
  }) {
    return AuthState(
      user:          clearUser ? null : user ?? this.user,
      isLoading:     isLoading ?? this.isLoading,
      isInitialized: isInitialized ?? this.isInitialized,
      error:         clearError ? null : error ?? this.error,
    );
  }
}

// ── Auth Notifier ─────────────────────────────────────────────────
class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repo;

  AuthNotifier(this._repo) : super(const AuthState()) {
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      final isLoggedIn = await _repo.isLoggedIn();
      if (isLoggedIn) {
        final user = await _repo.me();
        state = state.copyWith(user: user, isInitialized: true);
      } else {
        state = state.copyWith(isInitialized: true);
      }
    } catch (_) {
      state = state.copyWith(isInitialized: true, clearUser: true);
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final result = await _repo.login(email: email, password: password);
      state = state.copyWith(
        user:      result['user'] as UserModel,
        isLoading: false,
      );
      debugPrint('AUTH LOGIN SUCCESS: ${state.user?.role}');
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error:     extractException(e).message,
      );
      return false;
    }
  }

  Future<void> logout() async {
    debugPrint('========== LOGOUT STARTED ==========');

    state = state.copyWith(isLoading: true);

    try {
      await _repo.logout();

      debugPrint('LOGOUT API COMPLETED');
    } catch (e) {
      debugPrint('LOGOUT API ERROR: $e');
    } finally {
      state = state.copyWith(
        isLoading: false,
        clearUser: true,
      );

      debugPrint(
        'LOGOUT STATE UPDATED: '
            'user=${state.user}, '
            'isLoggedIn=${state.isLoggedIn}',
      );

      debugPrint('========== LOGOUT FINISHED ==========');
    }
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.watch(authRepositoryProvider));
});

// Convenience provider for current user
final currentUserProvider = Provider<UserModel?>((ref) {
  return ref.watch(authProvider).user;
});
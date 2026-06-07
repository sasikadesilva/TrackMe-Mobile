import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/auth_repository.dart';
import '../../../../core/network/dio_client.dart';

part 'auth_notifier.freezed.dart';

@freezed
class AuthState with _$AuthState {
  const factory AuthState.initial() = _Initial;
  const factory AuthState.loading() = _Loading;
  const factory AuthState.authenticated(UserModel user) = _Authenticated;
  const factory AuthState.unauthenticated() = _Unauthenticated;
  const factory AuthState.error(String message) = _Error;
}

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repo;

  AuthNotifier(this._repo) : super(const AuthState.initial()) {
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    state = const AuthState.loading();
    final user = _repo.getCachedUser();
    if (user != null) {
      try {
        final fresh = await _repo.getMe();
        state = AuthState.authenticated(fresh);
      } catch (_) {
        state = AuthState.authenticated(user);
      }
    } else {
      state = const AuthState.unauthenticated();
    }
  }

  Future<void> login({required String email, required String password}) async {
    try {
      state = const AuthState.loading();
      final user = await _repo.login(email: email, password: password);
      state = AuthState.authenticated(user);
    } on Exception catch (e) {
      final failure = e is DioException ? ApiFailure.fromDioException(e) : null;
      state = AuthState.error(failure?.message ?? e.toString());
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) async {
    try {
      state = const AuthState.loading();
      final user = await _repo.register(
        name: name, email: email, password: password, phone: phone,
      );
      state = AuthState.authenticated(user);
    } on Exception catch (e) {
      final failure = e is DioException ? ApiFailure.fromDioException(e) : null;
      state = AuthState.error(failure?.message ?? e.toString());
    }
  }

  Future<void> updateProfile({required String name, String? phone}) async {
    try {
      final user = await _repo.updateProfile(name: name, phone: phone);
      state = AuthState.authenticated(user);
    } catch (_) {
      rethrow;
    }
  }

  Future<void> logout() async {
    await _repo.logout();
    state = const AuthState.unauthenticated();
  }
}

final authNotifierProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.watch(authRepositoryProvider));
});

final currentUserProvider = Provider<UserModel?>((ref) {
  return ref.watch(authNotifierProvider).maybeWhen(
    authenticated: (user) => user,
    orElse: () => null,
  );
});

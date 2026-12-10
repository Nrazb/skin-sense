import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:skinsense/core/errors/failures.dart';
import 'package:skinsense/features/auth/data/auth_repository.dart';
import 'package:skinsense/features/auth/domain/entities/auth_user.dart';

class AuthState extends Equatable {
  const AuthState({this.user, this.loading = false, this.error});

  final AuthUser? user;
  final bool loading;
  final String? error;

  bool get isAuthenticated => user != null;

  AuthState copyWith({
    AuthUser? user,
    bool clearUser = false,
    bool? loading,
    String? error,
    bool clearError = false,
  }) {
    return AuthState(
      user: clearUser ? null : (user ?? this.user),
      loading: loading ?? this.loading,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [user, loading, error];
}

class AuthCubit extends Cubit<AuthState> {
  AuthCubit([AuthRepository? repository])
    : _repo = repository ?? AuthRepository(),
      super(const AuthState()) {
    restoreSession();
  }

  final AuthRepository _repo;

  Future<void> restoreSession() async {
    final cached = await _repo.getSavedSession();
    if (cached != null) {
      emit(state.copyWith(user: cached, clearError: true));
      try {
        final fresh = await _repo.fetchProfile();
        emit(state.copyWith(user: fresh, clearError: true));
      } on Failure {
        // Jika 401 terjadi, interceptor ApiClient otomatis menghapus token;
        // sinkronkan ulang state jika token sudah terhapus
        final stillValid = await _repo.getSavedSession();
        if (stillValid == null) {
          emit(const AuthState());
        }
      }
    }
  }

  Future<bool> login({required String email, required String password}) async {
    emit(state.copyWith(loading: true, clearError: true));
    try {
      final user = await _repo.login(email: email, password: password);
      emit(AuthState(user: user, loading: false));
      return true;
    } on Failure catch (f) {
      emit(state.copyWith(loading: false, error: f.message));
      return false;
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    emit(state.copyWith(loading: true, clearError: true));
    try {
      final user = await _repo.register(
        name: name,
        email: email,
        password: password,
      );
      emit(AuthState(user: user, loading: false));
      return true;
    } on Failure catch (f) {
      emit(state.copyWith(loading: false, error: f.message));
      return false;
    }
  }

  Future<bool> updateProfile({required String name, String? phone}) async {
    emit(state.copyWith(loading: true, clearError: true));
    try {
      final updated = await _repo.updateProfile(name: name, phone: phone);
      emit(AuthState(user: updated, loading: false));
      return true;
    } on Failure catch (f) {
      emit(state.copyWith(loading: false, error: f.message));
      return false;
    }
  }

  Future<void> logout() async {
    await _repo.logout();
    emit(const AuthState());
  }
}

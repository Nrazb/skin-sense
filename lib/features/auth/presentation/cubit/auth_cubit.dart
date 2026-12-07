import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:skinsense/core/errors/failures.dart';
import 'package:skinsense/features/auth/data/auth_repository.dart';
import 'package:skinsense/features/auth/domain/entities/auth_user.dart';

class AuthState extends Equatable {
  const AuthState({
    this.user,
    this.isLoading = false,
    this.errorMessage,
  });

  final AuthUser? user;
  final bool isLoading;
  final String? errorMessage;

  bool get isAuthenticated => user != null && user!.id.isNotEmpty;

  @override
  List<Object?> get props => [user, isLoading, errorMessage];
}

class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._repository)
      : super(AuthState(user: _repository.getCurrentUser()));

  final AuthRepository _repository;

  Future<bool> login({
    required String identifier,
    required String password,
  }) async {
    emit(AuthState(user: state.user, isLoading: true));
    try {
      final user = await _repository.login(
        identifier: identifier,
        password: password,
      );
      emit(AuthState(user: user, isLoading: false));
      return true;
    } on Failure catch (f) {
      emit(AuthState(user: null, isLoading: false, errorMessage: f.message));
      return false;
    } catch (e) {
      emit(AuthState(
        user: null,
        isLoading: false,
        errorMessage: 'Gagal masuk: ${e.toString().replaceFirst('Exception: ', '')}',
      ));
      return false;
    }
  }

  Future<bool> register({
    required String username,
    required String email,
    required String password,
  }) async {
    emit(AuthState(user: state.user, isLoading: true));
    try {
      final user = await _repository.register(
        username: username,
        email: email,
        password: password,
      );
      emit(AuthState(user: user, isLoading: false));
      return true;
    } on Failure catch (f) {
      emit(AuthState(user: null, isLoading: false, errorMessage: f.message));
      return false;
    } catch (e) {
      emit(AuthState(
        user: null,
        isLoading: false,
        errorMessage: 'Gagal mendaftar: ${e.toString().replaceFirst('Exception: ', '')}',
      ));
      return false;
    }
  }

  Future<void> logout() async {
    await _repository.logout();
    emit(const AuthState(user: null, isLoading: false));
  }
}

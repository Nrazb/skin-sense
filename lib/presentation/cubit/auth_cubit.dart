import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:skin_sense/domain/repositories/auth_repository.dart';

class AuthState {
  const AuthState({this.email, this.loading = false, this.error});

  /// Null berarti pengguna masih tamu.
  final String? email;
  final bool loading;
  final String? error;

  bool get loggedIn => email != null;
}

class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._repository) : super(const AuthState());

  final AuthRepository _repository;

  /// Mengembalikan true bila berhasil masuk atau daftar.
  Future<bool> submit({required bool register, required String email, required String password}) async {
    emit(const AuthState(loading: true));
    try {
      final result = register
          ? await _repository.register(email: email, password: password)
          : await _repository.login(email: email, password: password);
      emit(AuthState(email: result));
      return true;
    } catch (_) {
      emit(const AuthState(error: 'Gagal terhubung ke akun. Periksa data dan coba lagi.'));
      return false;
    }
  }

  void logout() => emit(const AuthState());
}

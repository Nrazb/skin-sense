import 'package:skin_sense/domain/repositories/auth_repository.dart';

/// Login palsu: semua email dan kata sandi yang lolos validasi UI diterima.
/// TODO: ganti dengan request ke API autentikasi.
class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl();

  @override
  Future<String> login({required String email, required String password}) async {
    await Future<void>.delayed(const Duration(milliseconds: 700));
    return email;
  }

  @override
  Future<String> register({required String email, required String password}) async {
    await Future<void>.delayed(const Duration(milliseconds: 700));
    return email;
  }
}

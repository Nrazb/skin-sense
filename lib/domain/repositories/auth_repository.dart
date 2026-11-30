abstract interface class AuthRepository {
  /// Mengembalikan email akun yang masuk; melempar Exception bila gagal.
  Future<String> login({required String email, required String password});

  Future<String> register({required String email, required String password});
}

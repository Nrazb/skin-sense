class AppConstants {
  AppConstants._();

  static const appName = 'SkinSense';
  static const disclaimer =
      'SkinSense bersifat edukatif dan bukan alat diagnosis medis. '
      'Untuk masalah kulit yang serius, konsultasikan dengan dokter spesialis kulit.';

  /// Default base URL backend FastAPI (selaras dengan backend CNN).
  static const defaultServerUrl =
      'https://chordamesodermal-unausterely-eileen.ngrok-free.dev';

  /// Endpoint klasifikasi pada backend FastAPI.
  static const classifyPath = '/api/predictions/detect';

  /// Endpoint autentikasi & riwayat scan pada backend FastAPI.
  static const loginPath = '/api/auth/login';
  static const registerPath = '/api/auth/register';
  static const scansPath = '/api/scans';

  static const connectionTimeout = Duration(seconds: 30);
  static const requestTimeout = Duration(seconds: 60);

  static const prefsOnboardingDone = 'onboarding_done';
  static const prefsServerUrl = 'server_url';
  static const prefsProfile = 'user_profile';
  static const prefsAuthUser = 'auth_user_session';
}

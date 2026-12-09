class AppConstants {
  AppConstants._();

  static const appName = 'SkinSense';
  static const disclaimer =
      'SkinSense bersifat edukatif dan bukan alat diagnosis medis. '
      'Untuk masalah kulit yang serius, konsultasikan dengan dokter spesialis kulit.';

  /// Isi dengan URL Ngrok / server backend yang sedang dijalankan temanmu
  static const defaultServerUrl =
      'https://chordamesodermal-unausterely-eileen.ngrok-free.dev';

  /// Sesuai dengan endpoint di app/routes/prediction_routes.py
  static const classifyPath = '/api/predictions/detect-and-recommend';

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

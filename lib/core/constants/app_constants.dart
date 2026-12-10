class AppConstants {
  AppConstants._();

  static const appName = 'SkinSense';
  static const disclaimer =
      'SkinSense bersifat edukatif dan bukan alat diagnosis medis. '
      'Untuk masalah kulit yang serius, konsultasikan dengan dokter spesialis kulit.';

  static const defaultServerUrl =
      'https://chordamesodermal-unausterely-eileen.ngrok-free.dev';

  // Endpoints
  static const registerPath = '/api/auth/register';
  static const loginPath = '/api/auth/login';
  static const profilePath = '/api/profile';
  static const classifyPath = '/api/predictions/detect-and-recommend';
  static const historyPath = '/api/history';

  static const connectionTimeout = Duration(seconds: 30);
  static const requestTimeout = Duration(seconds: 60);

  // SharedPreferences Keys
  static const prefsOnboardingDone = 'onboarding_done';
  static const prefsServerUrl = 'server_url';
  static const prefsProfile = 'user_profile';
  static const prefsAuthUser = 'auth_user_session';
  static const prefsAuthToken = 'auth_jwt_token';
}

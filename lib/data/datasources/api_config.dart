class ApiConfig {
  static const String baseUrl = 'http://10.0.163.127:8000';

  static const String detectEndpoint = '/api/predictions/detect';

  static const Duration connectionTimeout = Duration(seconds: 30);

  static const Duration receiveTimeout = Duration(seconds: 60);
}

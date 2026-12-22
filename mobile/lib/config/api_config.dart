// Configuration of backend communication
// and the predefined demonstration location.

class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000/api/v1',
  );

  static const Duration timeout = Duration(seconds: 10);

  // Predefined test location in Warsaw.
  static const double defaultLatitude = 52.2297;
  static const double defaultLongitude = 21.0122;
}

// Configuration of the external map tile service
// and interactive map behaviour.

class MapConfig {
  static const String tileUrl =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  static const String userAgentPackageName = 'com.parkingspot.parking_spot';

  static const String attribution = '© OpenStreetMap contributors';

  static const String copyrightUrl = 'https://www.openstreetmap.org/copyright';

  static const double initialZoom = 13;
  static const double minZoom = 3;
  static const double maxZoom = 19;

  // Maximum latitude supported by Web Mercator maps.
  static const double maxMapLatitude = 85.05112878;
}

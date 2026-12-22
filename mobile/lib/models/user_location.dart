// Represents the location used for a parking search.
// Coordinates may originate from the device, manual input, or a predefined test location.

enum LocationSource { device, manual, test }

class UserLocation {
  final double latitude;
  final double longitude;
  final LocationSource source;
  final double? accuracyMeters;

  const UserLocation({
    required this.latitude,
    required this.longitude,
    required this.source,
    this.accuracyMeters,
  });

  String get sourceLabel {
    switch (source) {
      case LocationSource.device:
        return 'Device location';
      case LocationSource.manual:
        return 'Manual location';
      case LocationSource.test:
        return 'Test location';
    }
  }

  static bool isValidCoordinates(double latitude, double longitude) {
    return latitude.isFinite &&
        longitude.isFinite &&
        latitude >= -90 &&
        latitude <= 90 &&
        longitude >= -180 &&
        longitude <= 180;
  }
}

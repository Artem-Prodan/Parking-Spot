// Provides access to native device location services.
// Handles location permissions, availability, and timeouts.

import 'dart:async';

import 'package:geolocator/geolocator.dart';

import '../models/user_location.dart';

class LocationException implements Exception {
  final String message;

  const LocationException(this.message);

  @override
  String toString() => message;
}

class LocationService {
  Future<UserLocation> getCurrentLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      throw const LocationException(
        'Location services are disabled. '
        'Enable location in Android settings.',
      );
    }

    var permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      throw const LocationException('Location permission was denied.');
    }

    if (permission == LocationPermission.deniedForever) {
      throw const LocationException(
        'Location permission is permanently denied. '
        'Enable it in the application settings.',
      );
    }

    if (permission != LocationPermission.whileInUse &&
        permission != LocationPermission.always) {
      throw const LocationException('Location permission is unavailable.');
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: const Duration(seconds: 20),
        ),
      );

      if (!UserLocation.isValidCoordinates(
        position.latitude,
        position.longitude,
      )) {
        throw const LocationException(
          'The device returned invalid coordinates.',
        );
      }

      return UserLocation(
        latitude: position.latitude,
        longitude: position.longitude,
        source: LocationSource.device,
        accuracyMeters: position.accuracy,
      );
    } on TimeoutException {
      throw const LocationException(
        'Unable to determine the device location in time.',
      );
    }
  }
}

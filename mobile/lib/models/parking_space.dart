class ParkingSpace {
  final String id;
  final String address;
  final double latitude;
  final double longitude;
  final int distanceM;
  final bool available;

  const ParkingSpace({
    required this.id,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.distanceM,
    required this.available,
  });

  factory ParkingSpace.fromJson(Map<String, dynamic> json) {
    return ParkingSpace(
      id: json['id'] as String,
      address: json['address'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      distanceM: json['distance_m'] as int,
      available: json['available'] as bool,
    );
  }
}

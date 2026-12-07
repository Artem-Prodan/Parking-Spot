import 'parking_space.dart';

class ParkingSearchResponse {
  final DateTime updatedAt;
  final List<ParkingSpace> spaces;

  const ParkingSearchResponse({required this.updatedAt, required this.spaces});

  factory ParkingSearchResponse.fromJson(Map<String, dynamic> json) {
    return ParkingSearchResponse(
      updatedAt: DateTime.parse(json['updated_at'] as String),
      spaces: (json['spaces'] as List<dynamic>)
          .map((item) => ParkingSpace.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}

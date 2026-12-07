import 'package:flutter_test/flutter_test.dart';
import 'package:parking_spot/models/parking_space.dart';

void main() {
  test('ParkingSpace parses JSON correctly', () {
    final space = ParkingSpace.fromJson({
      'id': 'test-id',
      'address': 'Test Parking',
      'latitude': 52.2297,
      'longitude': 21.0122,
      'distance_m': 30,
      'available': true,
    });

    expect(space.id, 'test-id');
    expect(space.address, 'Test Parking');
    expect(space.latitude, 52.2297);
    expect(space.longitude, 21.0122);
    expect(space.distanceM, 30);
    expect(space.available, isTrue);
  });
}

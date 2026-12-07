import 'package:flutter_test/flutter_test.dart';
import 'package:parking_spot/main.dart';

void main() {
  testWidgets('Parking Spot application launches', (tester) async {
    await tester.pumpWidget(const ParkingSpotApp());

    expect(find.text('Parking Spot'), findsOneWidget);
    expect(find.text('Nearby parking spaces'), findsOneWidget);
  });
}

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:parking_spot/screens/parking_list_screen.dart';
import 'package:parking_spot/services/api_client.dart';

void main() {
  testWidgets('Parking list displays retrieved parking data', (tester) async {
    final client = MockClient((request) async {
      return http.Response(
        jsonEncode({
          'updated_at': '2026-12-07T10:00:00Z',
          'spaces': [
            {
              'id': 'test-id',
              'address': 'Test Parking A',
              'latitude': 52.2297,
              'longitude': 21.0122,
              'distance_m': 30,
              'available': true,
            },
          ],
        }),
        200,
        headers: {'Content-Type': 'application/json'},
      );
    });

    final apiClient = ApiClient(client: client);
    addTearDown(apiClient.close);

    await tester.pumpWidget(
      MaterialApp(home: ParkingListScreen(apiClient: apiClient)),
    );

    await tester.pumpAndSettle();

    expect(find.text('Parking Spot'), findsOneWidget);
    expect(find.text('Test Parking A'), findsOneWidget);
    expect(find.text('30 m · Available'), findsOneWidget);
  });

  testWidgets('Parking list displays service errors', (tester) async {
    final client = MockClient((request) async {
      return http.Response(
        '{"detail": "Database is temporarily unavailable."}',
        503,
      );
    });

    final apiClient = ApiClient(client: client);
    addTearDown(apiClient.close);

    await tester.pumpWidget(
      MaterialApp(home: ParkingListScreen(apiClient: apiClient)),
    );

    await tester.pumpAndSettle();

    expect(find.text('Database is temporarily unavailable.'), findsOneWidget);

    expect(find.text('Retry'), findsOneWidget);
  });
}

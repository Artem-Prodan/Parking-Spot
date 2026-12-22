import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:parking_spot/screens/parking_list_screen.dart';
import 'package:parking_spot/services/api_client.dart';

void main() {
  testWidgets(
    'Manual location validates coordinates and updates parking search',
    (tester) async {
      final requests = <Uri>[];

      final client = MockClient((request) async {
        requests.add(request.url);

        return http.Response(
          jsonEncode({'updated_at': '2026-12-07T10:00:00Z', 'spaces': []}),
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

      // Verify the initial test location.
      expect(requests.length, 1);

      expect(requests.first.queryParameters['latitude'], '52.2297');

      expect(requests.first.queryParameters['longitude'], '21.0122');

      // Open the manual location dialog.
      await tester.tap(find.byTooltip('Change location'));

      await tester.pumpAndSettle();

      await tester.tap(find.text('Manual location'));

      await tester.pumpAndSettle();

      // Invalid coordinates must not trigger a request.
      await tester.enterText(find.byKey(const Key('manual-latitude')), '95');

      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();

      expect(requests.length, 1);

      // Enter valid coordinates.
      await tester.enterText(find.byKey(const Key('manual-latitude')), '52.23');

      await tester.enterText(
        find.byKey(const Key('manual-longitude')),
        '21.02',
      );

      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();

      // Verify that the new coordinates reached the API client.
      expect(requests.length, 2);

      expect(requests.last.queryParameters['latitude'], '52.23');

      expect(requests.last.queryParameters['longitude'], '21.02');

      expect(find.text('Manual location'), findsOneWidget);
    },
  );
}

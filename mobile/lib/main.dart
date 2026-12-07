import 'package:material_ui/material_ui.dart';

import 'screens/parking_list_screen.dart';

void main() {
  runApp(const ParkingSpotApp());
}

class ParkingSpotApp extends StatelessWidget {
  const ParkingSpotApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Parking Spot',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const ParkingListScreen(),
    );
  }
}

import 'package:material_ui/material_ui.dart';

class ParkingListScreen extends StatelessWidget {
  const ParkingListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Parking Spot')),
      body: const Center(child: Text('Nearby parking spaces')),
    );
  }
}

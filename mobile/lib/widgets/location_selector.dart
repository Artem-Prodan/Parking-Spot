// Displays the active search location and allows the user
// to select a different location source or enter coordinates.

import 'package:material_ui/material_ui.dart';

import '../models/user_location.dart';

class LocationSelector extends StatelessWidget {
  final UserLocation location;
  final bool isBusy;
  final bool isLocating;
  final String? errorMessage;
  final ValueChanged<LocationSource> onSelected;

  const LocationSelector({
    super.key,
    required this.location,
    required this.isBusy,
    required this.isLocating,
    required this.onSelected,
    this.errorMessage,
  });

  @override
  Widget build(BuildContext context) {
    final accuracy = location.accuracyMeters;

    return Card(
      margin: const EdgeInsets.all(12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.location_on_outlined),
                const SizedBox(width: 8),

                Expanded(
                  child: Text(
                    'Search location',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),

                PopupMenuButton<LocationSource>(
                  tooltip: 'Change location',
                  enabled: !isBusy,
                  onSelected: onSelected,
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: LocationSource.device,
                      child: Text('Device location'),
                    ),
                    PopupMenuItem(
                      value: LocationSource.manual,
                      child: Text('Manual location'),
                    ),
                    PopupMenuItem(
                      value: LocationSource.test,
                      child: Text('Test location'),
                    ),
                  ],
                ),
              ],
            ),

            Text(location.sourceLabel),

            Text(
              '${location.latitude.toStringAsFixed(6)}, '
              '${location.longitude.toStringAsFixed(6)}',
            ),

            if (accuracy != null && accuracy.isFinite && accuracy >= 0)
              Text('Estimated accuracy: ${accuracy.round()} m'),

            if (isLocating) ...[
              const SizedBox(height: 8),
              const Text('Determining device location...'),
              const LinearProgressIndicator(),
            ],

            if (errorMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                errorMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

Future<UserLocation?> showManualLocationDialog(
  BuildContext context,
  UserLocation currentLocation,
) {
  final formKey = GlobalKey<FormState>();

  var latitude = currentLocation.latitude.toStringAsFixed(6);
  var longitude = currentLocation.longitude.toStringAsFixed(6);

  double? parseCoordinate(String value) {
    return double.tryParse(value.trim().replaceAll(',', '.'));
  }

  String? validateCoordinate(String? value, double limit) {
    final number = parseCoordinate(value ?? '');

    if (number == null ||
        !number.isFinite ||
        number < -limit ||
        number > limit) {
      return 'Enter a value between -$limit and $limit.';
    }

    return null;
  }

  return showDialog<UserLocation>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Manual location'),
      scrollable: true,
      content: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              key: const Key('manual-latitude'),
              initialValue: latitude,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Latitude',
                helperText: '-90 to 90',
                border: OutlineInputBorder(),
              ),
              onChanged: (value) => latitude = value,
              validator: (value) => validateCoordinate(value, 90),
            ),

            const SizedBox(height: 16),

            TextFormField(
              key: const Key('manual-longitude'),
              initialValue: longitude,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Longitude',
                helperText: '-180 to 180',
                border: OutlineInputBorder(),
              ),
              onChanged: (value) => longitude = value,
              validator: (value) => validateCoordinate(value, 180),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Cancel'),
        ),

        FilledButton(
          onPressed: () {
            if (!formKey.currentState!.validate()) return;

            Navigator.pop(
              dialogContext,
              UserLocation(
                latitude: parseCoordinate(latitude)!,
                longitude: parseCoordinate(longitude)!,
                source: LocationSource.manual,
              ),
            );
          },
          child: const Text('Apply'),
        ),
      ],
    ),
  );
}

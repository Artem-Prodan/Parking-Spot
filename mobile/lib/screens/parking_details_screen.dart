import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../models/hold_response.dart';
import '../models/parking_space.dart';
import '../services/api_client.dart';

class ParkingDetailsScreen extends StatefulWidget {
  final ParkingSpace space;
  final ApiClient apiClient;

  const ParkingDetailsScreen({
    super.key,
    required this.space,
    required this.apiClient,
  });

  @override
  State<ParkingDetailsScreen> createState() => _ParkingDetailsScreenState();
}

class _ParkingDetailsScreenState extends State<ParkingDetailsScreen> {
  bool _isSubmitting = false;
  bool _outcomeUnknown = false;
  bool _requiresLogin = false;

  String? _operationId;
  String? _errorMessage;
  HoldResponse? _hold;

  Future<void> _createHold() async {
    if (_isSubmitting || _hold != null || _requiresLogin) return;

    // Preserve the identifier when retrying an uncertain request.
    _operationId ??= const Uuid().v4();

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final result = await widget.apiClient.createHold(
        spaceId: widget.space.id,
        operationId: _operationId!,
      );

      if (!mounted) return;

      setState(() {
        _hold = result;
        _isSubmitting = false;
        _outcomeUnknown = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;

      setState(() {
        _isSubmitting = false;
        _requiresLogin = error.type == ApiErrorType.unauthorized;

        // A rejected retry does not resolve an earlier uncertain write.
        _outcomeUnknown = _outcomeUnknown || error.outcomeUnknown;

        if (error.type == ApiErrorType.unauthorized) {
          _errorMessage = _outcomeUnknown
              ? 'Session expired or invalid. '
                    'The earlier hold result is unknown. '
                    'Return to the list and sign in again to check availability.'
              : 'Session expired or invalid. '
                    'Return to the list and sign in again.';

          if (!_outcomeUnknown) {
            _operationId = null;
          }
        } else if (_outcomeUnknown) {
          _errorMessage =
              '${error.message}\n'
              'The operation result is unknown. '
              'Retry to request the result using the same operation ID.';
        } else {
          _errorMessage = error.message;
          _operationId = null;
        }
      });
    }
  }

  Widget _buildHoldResult(HoldResponse hold) {
    final expired = !hold.holdExpiresAt.isAfter(DateTime.now());

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              expired ? Icons.info_outline : Icons.check_circle_outline,
              color: expired ? Colors.orange : Colors.green,
              size: 40,
            ),

            const SizedBox(height: 12),

            Text(
              expired
                  ? 'Hold was created but has expired'
                  : 'Temporary hold confirmed',
              style: Theme.of(context).textTheme.titleLarge,
            ),

            const SizedBox(height: 8),

            Text('Reservation ID: ${hold.reservationId}'),
            Text('Original status: ${hold.status}'),
            Text('Expires at: ${hold.holdExpiresAt.toLocal()}'),
            Text('Payment amount: ${hold.amount} ${hold.currency}'),

            const SizedBox(height: 8),

            const Text('Payment has not been made.'),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final space = widget.space;
    final hold = _hold;

    return PopScope(
      canPop: !_isSubmitting && !_outcomeUnknown,
      child: Scaffold(
        appBar: AppBar(title: const Text('Parking details')),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Icon(Icons.local_parking, size: 80),

            const SizedBox(height: 24),

            Text(
              space.address,
              style: Theme.of(context).textTheme.headlineSmall,
            ),

            const SizedBox(height: 12),

            Text('Distance: ${space.distanceM} m'),
            const Text('Distance type: geographical'),
            const Text('Data source: simulated records'),

            const SizedBox(height: 8),

            Text(
              'Availability at search time: '
              '${space.available ? "Available" : "Unavailable"}',
            ),

            const Divider(height: 40),

            const Text('Temporary hold: 5 minutes'),
            const Text('Simulated payment: 5.00 PLN'),

            const SizedBox(height: 24),

            if (hold != null) _buildHoldResult(hold),

            if (_errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  _errorMessage!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),

            if (_isSubmitting)
              const Center(child: CircularProgressIndicator())
            else if (hold == null)
              FilledButton(
                onPressed:
                    !_requiresLogin && (space.available || _outcomeUnknown)
                    ? _createHold
                    : null,
                child: Text(
                  _outcomeUnknown
                      ? 'Retry original request'
                      : 'Hold parking space',
                ),
              ),

            if (_outcomeUnknown && !_isSubmitting)
              TextButton(
                onPressed: () async {
                  final leave = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Unknown operation result'),
                      content: const Text(
                        'The server may have created the hold. '
                        'Leaving this screen will discard the local '
                        'retry information. Check parking availability '
                        'before starting another operation.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Stay'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Leave'),
                        ),
                      ],
                    ),
                  );

                  if (!mounted) return;

                  if (leave == true) {
                    setState(() {
                      _outcomeUnknown = false;
                    });

                    Navigator.of(this.context).pop();
                  }
                },
                child: const Text('Leave without confirmation'),
              ),
          ],
        ),
      ),
    );
  }
}

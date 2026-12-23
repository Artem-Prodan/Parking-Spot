// Displays nearby parking spaces based on the selected location.
// Handles parking search, location selection, error states,
// navigation, and session-related actions.

import 'package:material_ui/material_ui.dart';

import '../config/api_config.dart';
import '../models/parking_search_response.dart';
import '../models/user.dart';
import '../models/user_location.dart';
import '../services/api_client.dart';
import '../services/location_service.dart';
import '../widgets/location_selector.dart';
import 'parking_details_screen.dart';
import 'parking_map_screen.dart';

class ParkingListScreen extends StatefulWidget {
  final ApiClient? apiClient;
  final User? user;
  final Future<void> Function()? onLogout;

  const ParkingListScreen({
    super.key,
    this.apiClient,
    this.user,
    this.onLogout,
  });

  @override
  State<ParkingListScreen> createState() => _ParkingListScreenState();
}

class _ParkingListScreenState extends State<ParkingListScreen> {
  late final ApiClient _apiClient;

  final _locationService = LocationService();

  static const _testLocation = UserLocation(
    latitude: ApiConfig.defaultLatitude,
    longitude: ApiConfig.defaultLongitude,
    source: LocationSource.test,
  );

  UserLocation _location = _testLocation;

  ParkingSearchResponse? _data;

  String? _errorMessage;
  String? _locationError;

  bool _isLoading = false;
  bool _isLocating = false;

  bool get _isBusy => _isLoading || _isLocating;

  @override
  void initState() {
    super.initState();

    _apiClient = widget.apiClient ?? ApiClient();

    _loadParkingSpaces();
  }

  @override
  void dispose() {
    if (widget.apiClient == null) {
      _apiClient.close();
    }

    super.dispose();
  }

  // Retrieve parking data using the active search coordinates.
  Future<void> _loadParkingSpaces() async {
    if (_isBusy) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _data = null;
    });

    try {
      final result = await _apiClient.getParkingSpaces(
        latitude: _location.latitude,
        longitude: _location.longitude,
      );

      if (!mounted) return;

      setState(() {
        _data = result;
        _isLoading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;

      if (error.type == ApiErrorType.unauthorized && widget.onLogout != null) {
        await widget.onLogout!();
        return;
      }

      setState(() {
        _errorMessage = error.message;
        _isLoading = false;
      });
    }
  }

  // Apply new coordinates and refresh the parking search.
  Future<void> _applyLocation(UserLocation location) async {
    if (!mounted) return;

    setState(() {
      _location = location;
      _locationError = null;
    });

    await _loadParkingSpaces();
  }

  // Retrieve coordinates from native location services.
  Future<void> _useDeviceLocation() async {
    if (_isBusy) return;

    setState(() {
      _isLocating = true;
      _locationError = null;
    });

    UserLocation? location;

    try {
      location = await _locationService.getCurrentLocation();
    } on LocationException catch (error) {
      if (!mounted) return;

      setState(() {
        _locationError =
            '${error.message}\n'
            'Previous search location retained.';
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _locationError =
            'Unable to access device location.\n'
            'Previous search location retained.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLocating = false;
        });
      }
    }

    if (!mounted || location == null) return;

    await _applyLocation(location);
  }

  // Open the manual coordinate input dialog.
  Future<void> _useManualLocation() async {
    if (_isBusy) return;

    final location = await showManualLocationDialog(context, _location);

    if (!mounted || location == null) return;

    await _applyLocation(location);
  }

  // Handle the selected location source.
  Future<void> _selectLocation(LocationSource source) async {
    if (_isBusy) return;

    switch (source) {
      case LocationSource.device:
        await _useDeviceLocation();
        return;

      case LocationSource.manual:
        await _useManualLocation();
        return;

      case LocationSource.test:
        await _applyLocation(_testLocation);
        return;
    }
  }

  // Display the current parking search results on the map.
  Future<void> _openParkingMap() async {
    final data = _data;

    if (_isBusy || data == null) return;

    final shouldRefresh = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => ParkingMapScreen(
          location: _location,
          spaces: data.spaces,
          updatedAt: data.updatedAt,
          apiClient: _apiClient,
        ),
      ),
    );

    if (!mounted) return;

    if (shouldRefresh == true) {
      await _loadParkingSpaces();
    }
  }

  String _formatDistance(int distance) {
    if (distance < 1000) {
      return '$distance m';
    }

    return '${(distance / 1000).toStringAsFixed(1)} km';
  }

  Widget _buildBody() {
    if (_isLoading || _isLocating) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48),
              const SizedBox(height: 16),

              Text(_errorMessage!, textAlign: TextAlign.center),

              const SizedBox(height: 16),

              FilledButton(
                onPressed: _loadParkingSpaces,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final data = _data;

    if (data == null || data.spaces.isEmpty) {
      return const Center(child: Text('No parking spaces found.'));
    }

    return RefreshIndicator(
      onRefresh: _loadParkingSpaces,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(12),
        itemCount: data.spaces.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Nearby parking spaces',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),

                  const SizedBox(height: 4),

                  if (widget.user != null) ...[
                    Text('Signed in as: ${widget.user!.email}'),
                    Text('Role: ${widget.user!.role}'),
                    const SizedBox(height: 8),
                  ],

                  Text('${data.spaces.length} parking spaces'),

                  const Text('Simulated parking data · Geographical distance'),

                  Text(
                    'Updated: ${data.updatedAt.toLocal()}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            );
          }

          final space = data.spaces[index - 1];

          return Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),

              leading: Icon(
                Icons.local_parking,
                color: space.available ? Colors.green : Colors.grey,
                size: 32,
              ),

              title: Text(space.address),

              subtitle: Text(
                '${_formatDistance(space.distanceM)}'
                ' · ${space.available ? "Available" : "Unavailable"}',
              ),

              trailing: const Icon(Icons.chevron_right),

              onTap: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => ParkingDetailsScreen(
                      space: space,
                      apiClient: _apiClient,
                    ),
                  ),
                );

                if (!mounted) return;

                await _loadParkingSpaces();
              },
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Parking Spot'),
        actions: [
          IconButton(
            tooltip: 'Open parking map',
            onPressed: _isBusy || _data == null ? null : _openParkingMap,
            icon: const Icon(Icons.map_outlined),
          ),

          IconButton(
            tooltip: 'Refresh',
            onPressed: _isBusy ? null : _loadParkingSpaces,
            icon: const Icon(Icons.refresh),
          ),

          if (widget.onLogout != null)
            IconButton(
              tooltip: 'Sign out',
              onPressed: _isBusy
                  ? null
                  : () async {
                      await widget.onLogout!();
                    },
              icon: const Icon(Icons.logout),
            ),
        ],
      ),

      body: Column(
        children: [
          LocationSelector(
            location: _location,
            isBusy: _isBusy,
            isLocating: _isLocating,
            errorMessage: _locationError,
            onSelected: _selectLocation,
          ),

          Expanded(child: _buildBody()),
        ],
      ),
    );
  }
}

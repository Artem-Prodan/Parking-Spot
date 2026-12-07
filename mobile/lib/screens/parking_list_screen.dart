// Displays a list of nearby parking spaces.
// Loads parking data from the API and allows users
// to view parking details, refresh the list, and sign out.

import 'package:material_ui/material_ui.dart';

import '../config/api_config.dart';
import '../models/parking_search_response.dart';
import '../models/user.dart';
import '../services/api_client.dart';
import 'parking_details_screen.dart';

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

  ParkingSearchResponse? _data;
  String? _errorMessage;
  bool _isLoading = true;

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

  Future<void> _loadParkingSpaces() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await _apiClient.getParkingSpaces(
        latitude: ApiConfig.defaultLatitude,
        longitude: ApiConfig.defaultLongitude,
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

  String _formatDistance(int distance) {
    if (distance < 1000) {
      return '$distance m';
    }

    return '${(distance / 1000).toStringAsFixed(1)} km';
  }

  Widget _buildBody() {
    if (_isLoading) {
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
                  const Text('Simulated data · Test location'),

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
            tooltip: 'Refresh',
            onPressed: _isLoading ? null : _loadParkingSpaces,
            icon: const Icon(Icons.refresh),
          ),

          if (widget.onLogout != null)
            IconButton(
              tooltip: 'Sign out',
              onPressed: _isLoading
                  ? null
                  : () async {
                      await widget.onLogout!();
                    },
              icon: const Icon(Icons.logout),
            ),
        ],
      ),
      body: _buildBody(),
    );
  }
}

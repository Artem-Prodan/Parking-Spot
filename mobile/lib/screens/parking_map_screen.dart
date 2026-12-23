// Displays the selected search location and parking spaces on an interactive OpenStreetMap map.
// Parking availability is provided by the backend, not by the external map service.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/map_config.dart';
import '../models/parking_space.dart';
import '../models/user_location.dart';
import '../services/api_client.dart';
import 'parking_details_screen.dart';

class ParkingMapScreen extends StatefulWidget {
  final UserLocation location;
  final List<ParkingSpace> spaces;
  final DateTime updatedAt;
  final ApiClient apiClient;

  const ParkingMapScreen({
    super.key,
    required this.location,
    required this.spaces,
    required this.updatedAt,
    required this.apiClient,
  });

  @override
  State<ParkingMapScreen> createState() => _ParkingMapScreenState();
}

class _ParkingMapScreenState extends State<ParkingMapScreen> {
  final MapController _mapController = MapController();

  bool _hasTileError = false;
  bool _mapReady = false;

  int _tileLayerVersion = 0;

  LatLng get _searchPosition => LatLng(
    widget.location.latitude
        .clamp(-MapConfig.maxMapLatitude, MapConfig.maxMapLatitude)
        .toDouble(),
    widget.location.longitude,
  );

  bool get _locationOutsideMap =>
      widget.location.latitude.abs() > MapConfig.maxMapLatitude;

  List<ParkingSpace> get _visibleSpaces => widget.spaces.where((space) {
    return UserLocation.isValidCoordinates(space.latitude, space.longitude) &&
        space.latitude.abs() <= MapConfig.maxMapLatitude;
  }).toList();

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  // Register a map tile loading failure.
  void _reportTileError() {
    if (!mounted || _hasTileError) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _hasTileError) return;

      setState(() {
        _hasTileError = true;
      });
    });

    WidgetsBinding.instance.ensureVisualUpdate();
  }

  // Recreate the tile layer to retry failed requests.
  void _retryMapTiles() {
    setState(() {
      _hasTileError = false;
      _tileLayerVersion++;
    });
  }

  // Return the camera to the selected search location.
  void _centerOnLocation() {
    if (!_mapReady) return;

    _mapController.move(_searchPosition, MapConfig.initialZoom);
  }

  Future<void> _openCopyrightPage() async {
    final opened = await launchUrl(
      Uri.parse(MapConfig.copyrightUrl),
      mode: LaunchMode.externalApplication,
    );

    if (!mounted || opened) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Unable to open the OpenStreetMap copyright page.'),
      ),
    );
  }

  // Open the existing details screen.
  // Return to the parking list afterwards so availability
  // can be refreshed from the authoritative backend.
  Future<void> _openParkingDetails(ParkingSpace space) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) =>
            ParkingDetailsScreen(space: space, apiClient: widget.apiClient),
      ),
    );

    if (!mounted) return;

    Navigator.of(context).pop(true);
  }

  Marker _buildLocationMarker() {
    return Marker(
      point: _searchPosition,
      width: 40,
      height: 40,
      child: const Tooltip(
        message: 'Selected search location',
        child: Icon(Icons.my_location, color: Colors.blue, size: 32),
      ),
    );
  }

  Marker _buildParkingMarker(ParkingSpace space) {
    final color = space.available
        ? Colors.green.shade700
        : Colors.grey.shade700;

    final status = space.available ? 'Available' : 'Unavailable';

    return Marker(
      point: LatLng(space.latitude, space.longitude),
      width: 44,
      height: 44,
      child: Tooltip(
        message: '${space.address} — $status',
        child: GestureDetector(
          onTap: () => _openParkingDetails(space),
          child: Container(
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.local_parking,
              color: Colors.white,
              size: 24,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLocationInformation() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.location.sourceLabel,
            style: Theme.of(context).textTheme.titleMedium,
          ),

          Text(
            '${widget.location.latitude.toStringAsFixed(6)}, '
            '${widget.location.longitude.toStringAsFixed(6)}',
          ),

          const SizedBox(height: 4),

          Text(
            '${widget.spaces.length} parking spaces'
            ' · Simulated data',
          ),

          Text(
            'Updated: ${widget.updatedAt.toLocal()}',
            style: Theme.of(context).textTheme.bodySmall,
          ),

          if (_locationOutsideMap)
            const Text(
              'The selected latitude is outside the '
              'supported map projection.',
            ),
        ],
      ),
    );
  }

  Widget _buildTileErrorBanner() {
    return Material(
      color: Theme.of(context).colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            const Icon(Icons.cloud_off),

            const SizedBox(width: 8),

            const Expanded(
              child: Text(
                'Some map tiles could not be loaded. '
                'Parking data remains available.',
              ),
            ),

            TextButton(onPressed: _retryMapTiles, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label, IconData icon) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 18),

        const SizedBox(width: 4),

        Text(label),
      ],
    );
  }

  Widget _buildLegend() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 16,
        runSpacing: 8,
        children: [
          _buildLegendItem(Colors.blue, 'Location', Icons.my_location),

          _buildLegendItem(Colors.green, 'Available', Icons.local_parking),

          _buildLegendItem(Colors.grey, 'Unavailable', Icons.local_parking),
        ],
      ),
    );
  }

  Widget _buildMap() {
    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,

          options: MapOptions(
            initialCenter: _searchPosition,
            initialZoom: MapConfig.initialZoom,
            minZoom: MapConfig.minZoom,
            maxZoom: MapConfig.maxZoom,

            onMapReady: () {
              if (!mounted) return;

              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted) return;

                setState(() {
                  _mapReady = true;
                });
              });
            },
          ),

          children: [
            TileLayer(
              key: ValueKey(_tileLayerVersion),

              urlTemplate: MapConfig.tileUrl,

              userAgentPackageName: MapConfig.userAgentPackageName,

              maxNativeZoom: MapConfig.maxZoom.toInt(),

              errorTileCallback: (tile, error, stackTrace) {
                _reportTileError();
              },
            ),

            MarkerLayer(
              markers: [
                if (!_locationOutsideMap) _buildLocationMarker(),

                ..._visibleSpaces.map(_buildParkingMarker),
              ],
            ),
          ],
        ),

        // Keep attribution visible at all times.
        Positioned(
          right: 4,
          bottom: 4,
          child: Material(
            color: Colors.white,
            child: InkWell(
              onTap: _openCopyrightPage,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Text(
                  MapConfig.attribution,
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.black87,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Parking map'),

        actions: [
          IconButton(
            tooltip: 'Center on search location',
            onPressed: _mapReady ? _centerOnLocation : null,
            icon: const Icon(Icons.my_location),
          ),
        ],
      ),

      body: Column(
        children: [
          _buildLocationInformation(),

          if (_hasTileError) _buildTileErrorBanner(),

          Expanded(child: _buildMap()),

          _buildLegend(),
        ],
      ),
    );
  }
}

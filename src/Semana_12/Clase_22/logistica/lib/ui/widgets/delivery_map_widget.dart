import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:logistica/models/geo_point.dart';
import 'package:logistica/models/vehicle_position.dart';
import 'package:material_ui/material_ui.dart';

class DeliveryMapWidget extends StatefulWidget {
  const DeliveryMapWidget({
    super.key,
    required this.vehiclePosition,
    required this.deliveryPoint,
    this.routePoints = const <GeoPoint>[],
    this.showTiles = true,
    this.tileProvider,
    this.height = 280,
  });

  final VehiclePosition? vehiclePosition;
  final GeoPoint deliveryPoint;
  final List<GeoPoint> routePoints;
  final bool showTiles;
  final TileProvider? tileProvider;
  final double height;

  @override
  State<DeliveryMapWidget> createState() => _DeliveryMapWidgetState();
}

class _DeliveryMapWidgetState extends State<DeliveryMapWidget> {
  late final MapController _mapController;
  bool _isMapReady = false;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
  }

  @override
  void didUpdateWidget(covariant DeliveryMapWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldPos = oldWidget.vehiclePosition;
    final newPos = widget.vehiclePosition;
    final positionChanged =
        oldPos?.latitude != newPos?.latitude ||
        oldPos?.longitude != newPos?.longitude;

    if (positionChanged && _isMapReady) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_isMapReady) return;
        _adjustCamera();
      });
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  void _adjustCamera() {
    final vehicle = widget.vehiclePosition;
    final deliveryLatLng = LatLng(
      widget.deliveryPoint.latitude,
      widget.deliveryPoint.longitude,
    );
    if (vehicle == null) return;

    final vehicleLatLng = LatLng(vehicle.latitude, vehicle.longitude);
    final latDiff = (vehicleLatLng.latitude - deliveryLatLng.latitude).abs();
    final lngDiff = (vehicleLatLng.longitude - deliveryLatLng.longitude).abs();

    try {
      if (latDiff < 0.0005 && lngDiff < 0.0005) {
        _mapController.move(deliveryLatLng, 14.0);
      } else {
        _mapController.fitCamera(
          CameraFit.coordinates(
            coordinates: <LatLng>[deliveryLatLng, vehicleLatLng],
            padding: const EdgeInsets.all(48),
            maxZoom: 15.0,
          ),
        );
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final deliveryLatLng = LatLng(
      widget.deliveryPoint.latitude,
      widget.deliveryPoint.longitude,
    );
    final vehicle = widget.vehiclePosition;
    final vehicleLatLng = vehicle == null
        ? null
        : LatLng(vehicle.latitude, vehicle.longitude);

    final initialCenter = vehicleLatLng == null
        ? deliveryLatLng
        : LatLng(
            (deliveryLatLng.latitude + vehicleLatLng.latitude) / 2,
            (deliveryLatLng.longitude + vehicleLatLng.longitude) / 2,
          );

    final routePolylinePoints = widget.routePoints
        .map((point) => LatLng(point.latitude, point.longitude))
        .toList(growable: false);

    final markers = <Marker>[
      Marker(
        key: const Key('delivery-point-marker'),
        point: deliveryLatLng,
        width: 96,
        height: 64,
        alignment: Alignment.topCenter,
        child: _MapMarkerPin(
          label: 'Entrega',
          icon: Icons.location_on,
          color: colorScheme.error,
        ),
      ),
      if (vehicleLatLng != null)
        Marker(
          key: const Key('vehicle-marker'),
          point: vehicleLatLng,
          width: 96,
          height: 64,
          alignment: Alignment.topCenter,
          child: _MapMarkerPin(
            label: 'Vehículo',
            icon: Icons.directions_car,
            color: colorScheme.primary,
          ),
        ),
    ];

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border.all(color: colorScheme.outlineVariant),
          borderRadius: BorderRadius.circular(12),
        ),
        child: SizedBox(
          height: widget.height,
          child: Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: initialCenter,
                  initialZoom: 12.0,
                  backgroundColor: colorScheme.surfaceContainerHighest,
                  onMapReady: () {
                    _isMapReady = true;
                    if (widget.vehiclePosition != null) {
                      _adjustCamera();
                    }
                  },
                ),
                children: [
                  if (widget.showTiles)
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.epn.logistica',
                      tileProvider: widget.tileProvider,
                    ),
                  if (routePolylinePoints.length >= 2)
                    PolylineLayer(
                      polylines: <Polyline>[
                        Polyline(
                          points: routePolylinePoints,
                          color: colorScheme.primary,
                          strokeWidth: 4.0,
                        ),
                      ],
                    ),
                  MarkerLayer(markers: markers),
                ],
              ),
              Positioned(
                right: 8,
                bottom: 8,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colorScheme.surface.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: colorScheme.outlineVariant),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 3,
                      ),
                      child: Text(
                        '© OpenStreetMap',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MapMarkerPin extends StatelessWidget {
  const _MapMarkerPin({
    required this.label,
    required this.icon,
    required this.color,
  });

  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: colorScheme.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: color),
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Icon(icon, size: 28, color: color),
        ],
      ),
    );
  }
}

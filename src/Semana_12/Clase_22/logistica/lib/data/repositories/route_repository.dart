import 'package:logistica/core/app_constants.dart';
import 'package:logistica/data/services/routing_api_service.dart';
import 'package:logistica/models/geo_point.dart';
import 'package:logistica/models/route_estimate.dart';

class RouteRepository {
  RouteRepository({required this._routingApiService});

  final RoutingApiService _routingApiService;

  Future<RouteEstimate> fetchRouteToDelivery(GeoPoint vehicleLocation) {
    return _routingApiService.fetchRoute(
      origin: vehicleLocation,
      destination: const GeoPoint(
        latitude: AppConstants.deliveryLatitude,
        longitude: AppConstants.deliveryLongitude,
      ),
    );
  }
}

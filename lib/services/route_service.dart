import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import '../models/daily_route.dart';

class RouteService {
  final ApiClient _client;

  RouteService(this._client);

  Future<DailyRoute?> getDailyRoute() async {
    final data = await _client.get(ApiEndpoints.dailyRoute, auth: true);
    if (data.isEmpty) return null;
    return DailyRoute.fromJson(data);
  }

  Future<DailyRoute> planRoute({
    required double currentLat,
    required double currentLng,
    List<String>? locationIds,
  }) async {
    final body = <String, dynamic>{
      'currentLat': currentLat,
      'currentLng': currentLng,
    };
    if (locationIds != null) {
      body['locationIds'] = locationIds;
    }
    final data = await _client.post(ApiEndpoints.planRoute, body: body, auth: true);
    return DailyRoute.fromJson(data);
  }

  Future<DailyRoute> startRoute() async {
    final data = await _client.post(ApiEndpoints.startRoute, auth: true);
    return DailyRoute.fromJson(data);
  }

  Future<void> updateStopStatus({
    required String stopId,
    required String status,
  }) async {
    await _client.patch(
      ApiEndpoints.stopStatus(stopId),
      body: {'status': status},
      auth: true,
    );
  }

  Future<DailyRoute> modifyRoute({
    required double currentLat,
    required double currentLng,
    List<String>? addLocationIds,
    List<String>? removeStopIds,
  }) async {
    final body = <String, dynamic>{
      'currentLat': currentLat,
      'currentLng': currentLng,
    };
    if (addLocationIds != null && addLocationIds.isNotEmpty) {
      body['addLocationIds'] = addLocationIds;
    }
    if (removeStopIds != null && removeStopIds.isNotEmpty) {
      body['removeStopIds'] = removeStopIds;
    }
    final data = await _client.patch(
      ApiEndpoints.modifyRoute,
      body: body,
      auth: true,
    );
    return DailyRoute.fromJson(data);
  }
}

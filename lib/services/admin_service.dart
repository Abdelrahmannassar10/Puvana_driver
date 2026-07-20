import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import '../models/driver.dart';
import '../models/daily_route.dart';

class AdminService {
  final ApiClient _client;

  AdminService(this._client);

  Future<List<Driver>> getDrivers() async {
    final data = await _client.getList(ApiEndpoints.adminDrivers, auth: true);
    return data
        .map((e) => Driver.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Driver> createDriver({
    required String workerCode,
    required String password,
    required String name,
  }) async {
    final data = await _client.post(
      ApiEndpoints.adminCreateDriver,
      body: {
        'workerCode': workerCode,
        'password': password,
        'name': name,
      },
      auth: true,
    );
    return Driver.fromJson(data);
  }

  Future<List<DailyRoute>> getDriverRoutes(String driverId) async {
    final data = await _client.getList(
      '${ApiEndpoints.adminRoutes}?driverId=$driverId',
      auth: true,
    );
    return data
        .map((e) => DailyRoute.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> toggleDriverStatus(String driverId, bool isActive) async {
    await _client.patch(
      ApiEndpoints.adminDriverStatus(driverId),
      body: {'isActive': isActive},
      auth: true,
    );
  }

  Future<void> deleteDriver(String driverId) async {
    await _client.delete(
      ApiEndpoints.adminDriverDelete(driverId),
      auth: true,
    );
  }

  Future<Map<String, dynamic>?> getDriverLocation(String driverId) async {
    try {
      final data = await _client.get(
        ApiEndpoints.adminDriverLocation(driverId),
        auth: true,
      );
      return data;
    } catch (_) {
      return null;
    }
  }
}
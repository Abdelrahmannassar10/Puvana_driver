import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import '../models/driver.dart';

class DriverService {
  final ApiClient _client;

  DriverService(this._client);

  Future<Driver> getProfile() async {
    final data = await _client.get(ApiEndpoints.driverProfile, auth: true);
    return Driver.fromJson(data);
  }

  Future<Driver> updateOnlineStatus(bool isOnline) async {
    final data = await _client.patch(
      ApiEndpoints.driverOnlineStatus,
      body: {'isOnline': isOnline},
      auth: true,
    );
    return Driver.fromJson(data);
  }
}

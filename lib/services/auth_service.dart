import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import '../models/driver.dart';

class AuthService {
  final ApiClient _client;

  AuthService(this._client);

  Future<({String token, Driver driver})> login({
    required String workerCode,
    required String password,
  }) async {
    final data = await _client.post(
      ApiEndpoints.driverLogin,
      body: {'workerCode': workerCode, 'password': password},
    );

    final token = data['accessToken'] as String;
    final driver = Driver.fromJson(data['driver'] as Map<String, dynamic>);

    return (token: token, driver: driver);
  }

  Future<({String token, Map<String, dynamic> admin})> adminLogin({
    required String email,
    required String password,
  }) async {
    final data = await _client.post(
      ApiEndpoints.adminLogin,
      body: {'email': email, 'password': password},
    );

    final token = data['accessToken'] as String;
    final admin = data['admin'] as Map<String, dynamic>;

    return (token: token, admin: admin);
  }
}
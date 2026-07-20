import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../core/network/api_client.dart';
import 'admin_service.dart';
import 'auth_service.dart';
import 'driver_service.dart';
import 'route_service.dart';
import 'saved_location_service.dart';
import 'tracking_service.dart';

final secureStorageProvider = Provider<FlutterSecureStorage>((ref) {
  return const FlutterSecureStorage();
});

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(storage: ref.watch(secureStorageProvider));
});

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(ref.watch(apiClientProvider));
});

final driverServiceProvider = Provider<DriverService>((ref) {
  return DriverService(ref.watch(apiClientProvider));
});

final routeServiceProvider = Provider<RouteService>((ref) {
  return RouteService(ref.watch(apiClientProvider));
});

final savedLocationServiceProvider = Provider<SavedLocationService>((ref) {
  return SavedLocationService(ref.watch(apiClientProvider));
});

final adminServiceProvider = Provider<AdminService>((ref) {
  return AdminService(ref.watch(apiClientProvider));
});

final trackingServiceProvider = Provider<TrackingService>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return TrackingService(apiClient);
});

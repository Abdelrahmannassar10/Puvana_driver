import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/daily_route.dart';
import '../../models/driver.dart';
import '../../services/admin_service.dart';
import '../../services/service_providers.dart';

class AdminDriversState {
  final List<Driver> drivers;
  final bool loading;
  final String? error;

  const AdminDriversState({
    this.drivers = const [],
    this.loading = false,
    this.error,
  });

  AdminDriversState copyWith({
    List<Driver>? drivers,
    bool? loading,
    String? error,
  }) {
    return AdminDriversState(
      drivers: drivers ?? this.drivers,
      loading: loading ?? this.loading,
      error: error,
    );
  }
}

class AdminDriversNotifier extends StateNotifier<AdminDriversState> {
  final AdminService _service;

  AdminDriversNotifier(this._service) : super(const AdminDriversState());

  Future<void> load() async {
    state = state.copyWith(loading: true, error: null);
    try {
      final drivers = await _service.getDrivers();
      state = AdminDriversState(drivers: drivers, loading: false);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
    }
  }

  Future<List<DailyRoute>> getDriverRoutes(String driverId) async {
    try {
      return await _service.getDriverRoutes(driverId);
    } catch (_) {
      return [];
    }
  }

  Future<bool> createDriver({
    required String workerCode,
    required String password,
    required String name,
  }) async {
    try {
      await _service.createDriver(
        workerCode: workerCode,
        password: password,
        name: name,
      );
      await load();
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<void> toggleStatus(String driverId, bool isActive) async {
    try {
      await _service.toggleDriverStatus(driverId, isActive);
      await load();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> deleteDriver(String driverId) async {
    try {
      await _service.deleteDriver(driverId);
      await load();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }
}

final adminDriversProvider =
    StateNotifierProvider<AdminDriversNotifier, AdminDriversState>((ref) {
  final service = ref.watch(adminServiceProvider);
  return AdminDriversNotifier(service);
});
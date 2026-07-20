import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/daily_route.dart';
import '../../services/route_service.dart';
import '../../services/service_providers.dart';
class DailyRouteState {
  final DailyRoute? route;
  final bool loading;
  final String? error;

  const DailyRouteState({
    this.route,
    this.loading = false,
    this.error,
  });

  DailyRouteState copyWith({
    DailyRoute? route,
    bool? loading,
    String? error,
  }) {
    return DailyRouteState(
      route: route ?? this.route,
      loading: loading ?? this.loading,
      error: error,
    );
  }
}

class DailyRouteNotifier extends StateNotifier<DailyRouteState> {
  final RouteService _routeService;

  DailyRouteNotifier(this._routeService)
      : super(const DailyRouteState());

  Future<void> loadRoute() async {
    state = state.copyWith(loading: true, error: null);
    try {
      final route = await _routeService.getDailyRoute();
      state = DailyRouteState(route: route, loading: false);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
    }
  }

  Future<void> planRoute({
    required double currentLat,
    required double currentLng,
    List<String>? locationIds,
  }) async {
    state = state.copyWith(loading: true, error: null);
    try {
      final route = await _routeService.planRoute(
        currentLat: currentLat,
        currentLng: currentLng,
        locationIds: locationIds,
      );
      state = DailyRouteState(route: route, loading: false);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
    }
  }

  Future<void> startRoute() async {
    try {
      final route = await _routeService.startRoute();
      state = state.copyWith(route: route);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> updateStopStatus({
    required String stopId,
    required String status,
  }) async {
    try {
      await _routeService.updateStopStatus(stopId: stopId, status: status);
      await loadRoute();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> modifyRoute({
    required double currentLat,
    required double currentLng,
    List<String>? addLocationIds,
    List<String>? removeStopIds,
  }) async {
    state = state.copyWith(loading: true, error: null);
    try {
      final route = await _routeService.modifyRoute(
        currentLat: currentLat,
        currentLng: currentLng,
        addLocationIds: addLocationIds,
        removeStopIds: removeStopIds,
      );
      state = DailyRouteState(route: route, loading: false);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
    }
  }
}

final dailyRouteProvider =
    StateNotifierProvider<DailyRouteNotifier, DailyRouteState>((ref) {
  final routeService = ref.watch(routeServiceProvider);
  return DailyRouteNotifier(routeService);
});

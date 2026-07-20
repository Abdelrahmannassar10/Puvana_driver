import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'directions_service.dart';

class NavigationState {
  final bool isNavigating;
  final List<LatLng> polylinePoints;
  final int? distanceRemaining;
  final int? durationRemaining;
  final double? currentSpeed;
  final bool isNearDestination;
  final bool loading;
  final String? error;

  const NavigationState({
    this.isNavigating = false,
    this.polylinePoints = const [],
    this.distanceRemaining,
    this.durationRemaining,
    this.currentSpeed,
    this.isNearDestination = false,
    this.loading = false,
    this.error,
  });

  NavigationState copyWith({
    bool? isNavigating,
    List<LatLng>? polylinePoints,
    int? distanceRemaining,
    int? durationRemaining,
    double? currentSpeed,
    bool? isNearDestination,
    bool? loading,
    String? error,
  }) {
    return NavigationState(
      isNavigating: isNavigating ?? this.isNavigating,
      polylinePoints: polylinePoints ?? this.polylinePoints,
      distanceRemaining: distanceRemaining ?? this.distanceRemaining,
      durationRemaining: durationRemaining ?? this.durationRemaining,
      currentSpeed: currentSpeed ?? this.currentSpeed,
      isNearDestination: isNearDestination ?? this.isNearDestination,
      loading: loading ?? this.loading,
      error: error,
    );
  }
}

class NavigationNotifier extends StateNotifier<NavigationState> {
  final DirectionsService _directionsService;

  StreamSubscription<Position>? _positionSub;
  Timer? _refreshTimer;
  LatLng? _origin;
  LatLng? _destination;

  static const _arrivalRadius = 100.0;
  static const _refreshInterval = Duration(seconds: 15);

  NavigationNotifier(this._directionsService)
      : super(const NavigationState());

  Future<void> startNavigation({
    required double destLat,
    required double destLng,
  }) async {
    _destination = LatLng(destLat, destLng);
    state = state.copyWith(isNavigating: true, loading: true);

    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      _origin = LatLng(pos.latitude, pos.longitude);
    } catch (_) {}

    _startPositionStream();
    await _fetchRoute();
    _startRefreshTimer();

    state = state.copyWith(loading: false);
  }

  void _startPositionStream() {
    _positionSub?.cancel();
    _positionSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
        timeLimit: null,
      ),
    ).listen(_onPositionUpdate, onError: (_) {});
  }

  void _onPositionUpdate(Position position) {
    _origin = LatLng(position.latitude, position.longitude);

    final speed = position.speed > 0 ? position.speed : 0.0;
    state = state.copyWith(currentSpeed: speed);

    if (_destination != null) {
      final dist =
          DirectionsService.calculateDistance(_origin!, _destination!);
      final isNear = dist < _arrivalRadius;
      if (isNear != state.isNearDestination) {
        state = state.copyWith(isNearDestination: isNear);
      }
    }
  }

  void _startRefreshTimer() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(_refreshInterval, (_) {
      if (state.isNavigating) _fetchRoute();
    });
  }

  Future<void> _fetchRoute() async {
    if (_origin == null || _destination == null) return;

    final result = await _directionsService.getDirections(
      origin: _origin!,
      destination: _destination!,
    );

    if (result != null) {
      state = state.copyWith(
        polylinePoints: result.polylinePoints,
        distanceRemaining: result.distanceMeters,
        durationRemaining: result.durationSeconds,
      );
    } else {
      final dist = DirectionsService.calculateDistance(_origin!, _destination!);
      final durationSec = (dist / 8.33).round();
      state = state.copyWith(
        polylinePoints: [_origin!, _destination!],
        distanceRemaining: dist.round(),
        durationRemaining: durationSec,
      );
    }
  }

  Future<void> navigateToNext({
    required double destLat,
    required double destLng,
  }) async {
    _destination = LatLng(destLat, destLng);
    state = state.copyWith(
      loading: true,
      isNearDestination: false,
      polylinePoints: const [],
    );

    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      _origin = LatLng(pos.latitude, pos.longitude);
    } catch (_) {}

    await _fetchRoute();
    state = state.copyWith(loading: false);
  }

  void stopNavigation() {
    _positionSub?.cancel();
    _refreshTimer?.cancel();
    _positionSub = null;
    _refreshTimer = null;
    _origin = null;
    _destination = null;
    state = const NavigationState();
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    _refreshTimer?.cancel();
    super.dispose();
  }
}

final navigationProvider =
    StateNotifierProvider<NavigationNotifier, NavigationState>((ref) {
  return NavigationNotifier(DirectionsService());
});
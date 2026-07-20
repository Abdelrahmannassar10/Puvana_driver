import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';

class TrackingService {
  final ApiClient _client;
  StreamSubscription<Position>? _positionSub;
  Timer? _locationTimer;
  bool _isTracking = false;

  TrackingService(this._client);

  bool get isTracking => _isTracking;

  void startTracking() {
    if (_isTracking) return;
    _isTracking = true;

    _positionSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      ),
    ).listen((Position pos) {
      _sendLocation(pos.latitude, pos.longitude);
    });

    _locationTimer = Timer.periodic(const Duration(seconds: 15), (_) async {
      try {
        final pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 8),
          ),
        );
        _sendLocation(pos.latitude, pos.longitude);
      } catch (_) {}
    });
  }

  void stopTracking() {
    _isTracking = false;
    _positionSub?.cancel();
    _positionSub = null;
    _locationTimer?.cancel();
    _locationTimer = null;
  }

  void _sendLocation(double lat, double lng) {
    _client.post(
      ApiEndpoints.driverLocation,
      body: {'lat': lat, 'lng': lng},
      auth: true,
    ).catchError((_) {});
  }

  void dispose() {
    stopTracking();
  }
}
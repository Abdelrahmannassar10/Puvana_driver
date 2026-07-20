import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class LocationState {
  final LatLng? position;
  final bool loading;
  final String? error;

  const LocationState({this.position, this.loading = false, this.error});

  LocationState copyWith({LatLng? position, bool? loading, String? error}) {
    return LocationState(
      position: position ?? this.position,
      loading: loading ?? this.loading,
      error: error,
    );
  }
}

class LocationNotifier extends StateNotifier<LocationState> {
  LocationNotifier() : super(const LocationState()) {
    fetchLocation();
  }

  Future<void> fetchLocation() async {
    state = state.copyWith(loading: true, error: null);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        state = state.copyWith(
          loading: false,
          error: 'Location services are disabled. Please enable GPS.',
        );
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          state = state.copyWith(
            loading: false,
            error: 'Location permission denied. Enable it in Settings.',
          );
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        state = state.copyWith(
          loading: false,
          error: 'Location permission permanently denied. Enable it in Settings.',
        );
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      state = LocationState(
        position: LatLng(pos.latitude, pos.longitude),
        loading: false,
      );
    } catch (e) {
      state = state.copyWith(
        loading: false,
        error: 'Could not get location. Using default position.',
      );
    }
  }
}

final locationProvider =
    StateNotifierProvider<LocationNotifier, LocationState>((ref) {
  return LocationNotifier();
});

final userLocationProvider = Provider<LatLng?>((ref) {
  return ref.watch(locationProvider).position;
});

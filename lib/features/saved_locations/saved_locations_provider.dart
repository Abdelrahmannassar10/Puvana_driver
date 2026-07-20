import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/saved_location.dart';
import '../../services/saved_location_service.dart';
import '../../services/service_providers.dart';

class SavedLocationsState {
  final List<SavedLocation> locations;
  final bool loading;
  final String? error;

  const SavedLocationsState({
    this.locations = const [],
    this.loading = false,
    this.error,
  });

  SavedLocationsState copyWith({
    List<SavedLocation>? locations,
    bool? loading,
    String? error,
  }) {
    return SavedLocationsState(
      locations: locations ?? this.locations,
      loading: loading ?? this.loading,
      error: error,
    );
  }
}

class SavedLocationsNotifier extends StateNotifier<SavedLocationsState> {
  final SavedLocationService _service;

  SavedLocationsNotifier(this._service) : super(const SavedLocationsState());

  Future<void> load() async {
    state = state.copyWith(loading: true, error: null);
    try {
      final locations = await _service.getAll();
      state = SavedLocationsState(locations: locations, loading: false);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
    }
  }

  Future<SavedLocation?> add({
    required String name,
    required double lat,
    required double lng,
  }) async {
    try {
      final created = await _service.create(name: name, lat: lat, lng: lng);
      await load();
      return created;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return null;
    }
  }
}

final savedLocationsProvider =
    StateNotifierProvider<SavedLocationsNotifier, SavedLocationsState>((ref) {
  final service = ref.watch(savedLocationServiceProvider);
  return SavedLocationsNotifier(service);
});

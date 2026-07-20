import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import '../models/saved_location.dart';

class SavedLocationService {
  final ApiClient _client;

  SavedLocationService(this._client);

  Future<List<SavedLocation>> getAll() async {
    final data = await _client.getList(ApiEndpoints.savedLocations, auth: true);
    return data
        .map((e) => SavedLocation.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<SavedLocation> create({
    required String name,
    required double lat,
    required double lng,
  }) async {
    final data = await _client.post(
      ApiEndpoints.savedLocations,
      body: {'name': name, 'lat': lat, 'lng': lng},
      auth: true,
    );
    return SavedLocation.fromJson(data);
  }
}

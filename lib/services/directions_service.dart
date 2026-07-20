import 'dart:convert';
import 'dart:math' as math;
import 'package:http/http.dart' as http;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';

class DirectionsResponse {
  final List<LatLng> polylinePoints;
  final int distanceMeters;
  final int durationSeconds;

  DirectionsResponse({
    required this.polylinePoints,
    required this.distanceMeters,
    required this.durationSeconds,
  });
}

class DirectionsService {
  final http.Client _client;
  static const _googleUrl = 'https://maps.googleapis.com/maps/api/directions/json';

  DirectionsService({http.Client? client}) : _client = client ?? http.Client();

  Future<DirectionsResponse?> getDirections({
    required LatLng origin,
    required LatLng destination,
  }) async {
    final result = await _fromBackend(origin, destination);
    if (result != null) return result;

    return _fromGoogle(origin, destination);
  }

  Future<DirectionsResponse?> _fromBackend(LatLng origin, LatLng destination) async {
    try {
      final client = ApiClient();
      final data = await client.post(
        ApiEndpoints.directions,
        body: {
          'originLat': origin.latitude,
          'originLng': origin.longitude,
          'destLat': destination.latitude,
          'destLng': destination.longitude,
        },
        auth: true,
      );
      final polylineList = data['polyline'] as List;
      if (polylineList.isEmpty) return null;

      final points = polylineList
          .map((p) => LatLng(
                (p['lat'] as num).toDouble(),
                (p['lng'] as num).toDouble(),
              ))
          .toList();

      return DirectionsResponse(
        polylinePoints: points,
        distanceMeters: (data['distanceMeters'] as num?)?.toInt() ?? 0,
        durationSeconds: (data['durationSeconds'] as num?)?.toInt() ?? 0,
      );
    } catch (_) {
      return null;
    }
  }

  Future<DirectionsResponse?> _fromGoogle(LatLng origin, LatLng destination) async {
    final apiKey = 'AIzaSyDy83WUVHH7VqMFdF_rr-D2Zo6KR4eccXA';
    final uri = Uri.parse(_googleUrl).replace(queryParameters: {
      'origin': '${origin.latitude},${origin.longitude}',
      'destination': '${destination.latitude},${destination.longitude}',
      'key': apiKey,
      'mode': 'driving',
      'alternatives': 'false',
    });

    try {
      final response = await _client.get(uri).timeout(
            const Duration(seconds: 15),
          );

      if (response.statusCode != 200) return null;

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (data['status'] != 'OK') return null;

      final routes = data['routes'] as List;
      if (routes.isEmpty) return null;

      final route = routes[0] as Map<String, dynamic>;
      final overviewPolyline =
          route['overview_polyline'] as Map<String, dynamic>;
      final encoded = overviewPolyline['points'] as String;
      final points = _decodePolyline(encoded);

      final legs = route['legs'] as List;
      int totalDistance = 0;
      int totalDuration = 0;
      for (final leg in legs) {
        final dist = leg['distance'] as Map<String, dynamic>;
        final dur = leg['duration'] as Map<String, dynamic>;
        totalDistance += dist['value'] as int;
        totalDuration += dur['value'] as int;
      }

      return DirectionsResponse(
        polylinePoints: points,
        distanceMeters: totalDistance,
        durationSeconds: totalDuration,
      );
    } catch (_) {
      return null;
    }
  }

  static List<LatLng> _decodePolyline(String encoded) {
    final points = <LatLng>[];
    int index = 0;
    int lat = 0;
    int lng = 0;

    while (index < encoded.length) {
      int shift = 0;
      int result = 0;
      int byte;
      do {
        byte = encoded.codeUnitAt(index++) - 63;
        result |= (byte & 0x1f) << shift;
        shift += 5;
      } while (byte >= 0x20);
      final dlat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lat += dlat;

      shift = 0;
      result = 0;
      do {
        byte = encoded.codeUnitAt(index++) - 63;
        result |= (byte & 0x1f) << shift;
        shift += 5;
      } while (byte >= 0x20);
      final dlng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lng += dlng;

      points.add(LatLng(lat / 1e5, lng / 1e5));
    }

    return points;
  }

  static double calculateDistance(LatLng a, LatLng b) {
    const R = 6371000;
    final dLat = _toRad(b.latitude - a.latitude);
    final dLng = _toRad(b.longitude - a.longitude);
    final sinDLat = math.sin(dLat / 2);
    final sinDLng = math.sin(dLng / 2);
    final lat1 = _toRad(a.latitude);
    final lat2 = _toRad(b.latitude);
    final h = sinDLat * sinDLat +
        sinDLng * sinDLng * math.cos(lat1) * math.cos(lat2);
    return R * 2 * math.atan2(math.sqrt(h), math.sqrt(1 - h));
  }

  static double _toRad(double deg) => deg * math.pi / 180;
}
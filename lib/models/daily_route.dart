import 'stop.dart';

class DailyRoute {
  final String id;
  final String driverId;
  final String date;
  final String status;
  final int currentStopIndex;
  final List<RouteStop> stops;

  DailyRoute({
    required this.id,
    required this.driverId,
    required this.date,
    required this.status,
    required this.currentStopIndex,
    required this.stops,
  });

  factory DailyRoute.fromJson(Map<String, dynamic> json) {
    return DailyRoute(
      id: json['_id'] as String,
      driverId: json['driverId'] as String,
      date: json['date'] as String,
      status: json['status'] as String,
      currentStopIndex: json['currentStopIndex'] as int,
      stops: (json['stops'] as List)
          .map((s) => RouteStop.fromJson(s as Map<String, dynamic>))
          .toList(),
    );
  }

  RouteStop? get currentStop =>
      currentStopIndex >= 0 && currentStopIndex < stops.length
          ? stops[currentStopIndex]
          : null;
}

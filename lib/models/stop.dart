class RouteStop {
  final String id;
  final String? savedLocationId;
  final String name;
  final double lat;
  final double lng;
  final int order;
  final String status;
  final int? etaMinutes;
  final double? distanceMeters;
  final DateTime? arrivedAt;
  final DateTime? completedAt;

  RouteStop({
    required this.id,
    required this.savedLocationId,
    required this.name,
    required this.lat,
    required this.lng,
    required this.order,
    required this.status,
    this.etaMinutes,
    this.distanceMeters,
    this.arrivedAt,
    this.completedAt,
  });

  factory RouteStop.fromJson(Map<String, dynamic> json) {
    return RouteStop(
      id: json['_id'] as String,
      savedLocationId: json['savedLocationId'] as String?,
      name: json['name'] as String,
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      order: json['order'] as int,
      status: json['status'] as String,
      etaMinutes: json['etaMinutes'] as int?,
      distanceMeters: (json['distanceMeters'] as num?)?.toDouble(),
      arrivedAt: json['arrivedAt'] != null ? DateTime.parse(json['arrivedAt'] as String) : null,
      completedAt: json['completedAt'] != null ? DateTime.parse(json['completedAt'] as String) : null,
    );
  }
}

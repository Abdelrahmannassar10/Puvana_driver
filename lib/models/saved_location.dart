class SavedLocation {
  final String id;
  final String name;
  final double lat;
  final double lng;

  SavedLocation({
    required this.id,
    required this.name,
    required this.lat,
    required this.lng,
  });

  factory SavedLocation.fromJson(Map<String, dynamic> json) {
    return SavedLocation(
      id: (json['_id'] ?? json['id']) as String,
      name: json['name'] as String,
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'lat': lat,
        'lng': lng,
      };
}

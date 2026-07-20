class Driver {
  final String id;
  final String workerCode;
  final String name;
  final bool isActive;
  final bool isOnline;

  Driver({
    required this.id,
    required this.workerCode,
    required this.name,
    required this.isActive,
    this.isOnline = false,
  });

  factory Driver.fromJson(Map<String, dynamic> json) {
    return Driver(
      id: (json['_id'] ?? json['id']) as String,
      workerCode: json['workerCode'] as String,
      name: json['name'] as String,
      isActive: json['isActive'] as bool? ?? true,
      isOnline: json['isOnline'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'workerCode': workerCode,
        'name': name,
        'isActive': isActive,
        'isOnline': isOnline,
      };
}

import 'package:hive/hive.dart';
import '../../../../core/constants/app_constants.dart';

part 'vehicle_model.g.dart';

@HiveType(typeId: AppConstants.vehicleDocTypeId)
class VehicleDocumentModel extends HiveObject {
  @HiveField(0) String id;
  @HiveField(1) String type;
  @HiveField(2) String name;
  @HiveField(3) String? fileUrl;
  @HiveField(4) DateTime? expiryDate;
  @HiveField(5) DateTime? issueDate;
  @HiveField(6) String? notes;

  VehicleDocumentModel({
    required this.id,
    required this.type,
    required this.name,
    this.fileUrl,
    this.expiryDate,
    this.issueDate,
    this.notes,
  });

  factory VehicleDocumentModel.fromJson(Map<String, dynamic> json) => VehicleDocumentModel(
    id: json['_id'] ?? json['id'] ?? '',
    type: json['type'] ?? 'other',
    name: json['name'] ?? '',
    fileUrl: json['fileUrl'],
    expiryDate: json['expiryDate'] != null ? DateTime.tryParse(json['expiryDate']) : null,
    issueDate: json['issueDate'] != null ? DateTime.tryParse(json['issueDate']) : null,
    notes: json['notes'],
  );
}

@HiveType(typeId: AppConstants.serviceRecordTypeId)
class ServiceRecordModel extends HiveObject {
  @HiveField(0) String id;
  @HiveField(1) DateTime date;
  @HiveField(2) String description;
  @HiveField(3) double cost;
  @HiveField(4) String? serviceType;
  @HiveField(5) int? mileage;
  @HiveField(6) String? serviceCenter;
  @HiveField(7) String? notes;

  ServiceRecordModel({
    required this.id,
    required this.date,
    required this.description,
    required this.cost,
    this.serviceType,
    this.mileage,
    this.serviceCenter,
    this.notes,
  });

  factory ServiceRecordModel.fromJson(Map<String, dynamic> json) => ServiceRecordModel(
    id: json['_id'] ?? json['id'] ?? '',
    date: DateTime.parse(json['date']),
    description: json['description'] ?? '',
    cost: (json['cost'] ?? 0).toDouble(),
    serviceType: json['serviceType'],
    mileage: json['mileage'],
    serviceCenter: json['serviceCenter'],
    notes: json['notes'],
  );
}

@HiveType(typeId: AppConstants.vehicleTypeId)
class VehicleModel extends HiveObject {
  @HiveField(0) String id;
  @HiveField(1) String make;
  @HiveField(2) String model;
  @HiveField(3) int year;
  @HiveField(4) String plateNumber;
  @HiveField(5) String? color;
  @HiveField(6) String? fuelType;
  @HiveField(7) String? vehicleType;
  @HiveField(8) int currentMileage;
  @HiveField(9) String? photo;
  @HiveField(10) List<VehicleDocumentModel> documents;
  @HiveField(11) List<ServiceRecordModel> services;
  @HiveField(12) String? notes;
  @HiveField(13) bool syncPending;

  VehicleModel({
    required this.id,
    required this.make,
    required this.model,
    required this.year,
    required this.plateNumber,
    this.color,
    this.fuelType,
    this.vehicleType,
    this.currentMileage = 0,
    this.photo,
    this.documents = const [],
    this.services = const [],
    this.notes,
    this.syncPending = false,
  });

  factory VehicleModel.fromJson(Map<String, dynamic> json) => VehicleModel(
    id: json['_id'] ?? json['id'] ?? '',
    make: json['make'] ?? '',
    model: json['model'] ?? '',
    year: json['year'] ?? 0,
    plateNumber: json['plateNumber'] ?? '',
    color: json['color'],
    fuelType: json['fuelType'],
    vehicleType: json['vehicleType'],
    currentMileage: json['currentMileage'] ?? 0,
    photo: json['photo'],
    documents: (json['documents'] as List? ?? [])
        .map((d) => VehicleDocumentModel.fromJson(d))
        .toList(),
    services: (json['services'] as List? ?? [])
        .map((s) => ServiceRecordModel.fromJson(s))
        .toList(),
    notes: json['notes'],
  );

  String get displayName => '$make $model ($year)';

  double get totalMaintenanceCost =>
      services.fold(0, (sum, s) => sum + s.cost);

  List<VehicleDocumentModel> get expiringDocuments {
    final now = DateTime.now();
    final in30 = now.add(const Duration(days: 30));
    return documents.where((d) =>
      d.expiryDate != null && d.expiryDate!.isAfter(now) && d.expiryDate!.isBefore(in30)
    ).toList();
  }
}

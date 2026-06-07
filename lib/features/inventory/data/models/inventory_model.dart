import 'package:hive/hive.dart';
import '../../../../core/constants/app_constants.dart';

part 'inventory_model.g.dart';

@HiveType(typeId: AppConstants.inventoryTypeId)
class InventoryModel extends HiveObject {
  @HiveField(0) String id;
  @HiveField(1) String name;
  @HiveField(2) String? description;
  @HiveField(3) String? category;
  @HiveField(4) String unit;
  @HiveField(5) double quantity;
  @HiveField(6) double lowStockAlert;
  @HiveField(7) double? sellingPrice;
  @HiveField(8) double? buyingPrice;
  @HiveField(9) bool isActive;
  @HiveField(10) DateTime createdAt;

  InventoryModel({
    required this.id,
    required this.name,
    this.description,
    this.category,
    this.unit = 'pcs',
    this.quantity = 0,
    this.lowStockAlert = 5,
    this.sellingPrice,
    this.buyingPrice,
    this.isActive = true,
    required this.createdAt,
  });

  bool get isLowStock => quantity <= lowStockAlert;

  factory InventoryModel.fromJson(Map<String, dynamic> json) => InventoryModel(
    id: json['_id'] ?? json['id'] ?? '',
    name: json['name'] ?? '',
    description: json['description'],
    category: json['category'],
    unit: json['unit'] ?? 'pcs',
    quantity: (json['quantity'] ?? 0).toDouble(),
    lowStockAlert: (json['lowStockAlert'] ?? 5).toDouble(),
    sellingPrice: json['sellingPrice'] != null ? (json['sellingPrice']).toDouble() : null,
    buyingPrice: json['buyingPrice'] != null ? (json['buyingPrice']).toDouble() : null,
    isActive: json['isActive'] != false,
    createdAt: json['createdAt'] != null ? DateTime.parse(json['createdAt']) : DateTime.now(),
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    if (description != null) 'description': description,
    if (category != null) 'category': category,
    'unit': unit,
    'quantity': quantity,
    'lowStockAlert': lowStockAlert,
    if (sellingPrice != null) 'sellingPrice': sellingPrice,
    if (buyingPrice != null) 'buyingPrice': buyingPrice,
  };
}

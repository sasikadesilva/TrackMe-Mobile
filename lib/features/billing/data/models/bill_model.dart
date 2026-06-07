import 'dart:ui' show Color;
import 'package:hive/hive.dart';
import '../../../../core/constants/app_constants.dart';

part 'bill_model.g.dart';

@HiveType(typeId: AppConstants.billItemTypeId)
class BillItemModel extends HiveObject {
  @HiveField(0) String name;
  @HiveField(1) double quantity;
  @HiveField(2) double unitPrice;
  @HiveField(3) double total;
  @HiveField(4) String? unit;

  BillItemModel({required this.name, required this.quantity, required this.unitPrice, required this.total, this.unit});

  factory BillItemModel.fromJson(Map<String, dynamic> json) => BillItemModel(
    name: json['name'] ?? '',
    quantity: (json['quantity'] ?? 0).toDouble(),
    unitPrice: (json['unitPrice'] ?? 0).toDouble(),
    total: (json['total'] ?? 0).toDouble(),
    unit: json['unit'],
  );

  Map<String, dynamic> toJson() => {'name': name, 'quantity': quantity, 'unitPrice': unitPrice, 'unit': unit ?? 'pcs'};
}

@HiveType(typeId: AppConstants.billTypeId)
class BillModel extends HiveObject {
  @HiveField(0) String id;
  @HiveField(1) String billNumber;
  @HiveField(2) String customerName;
  @HiveField(3) String? customerPhone;
  @HiveField(4) List<BillItemModel> items;
  @HiveField(5) double subtotal;
  @HiveField(6) double total;
  @HiveField(7) String status;
  @HiveField(8) DateTime billDate;
  @HiveField(9) String shareId;
  @HiveField(10) String? notes;
  @HiveField(11) double discountValue;
  @HiveField(12) double taxRate;
  @HiveField(13) bool isShared;
  @HiveField(14) String? sharedByName;
  @HiveField(15) bool includedInAnalytics;
  @HiveField(16) String? customerAddress;

  BillModel({
    required this.id,
    required this.billNumber,
    required this.customerName,
    this.customerPhone,
    this.customerAddress,
    required this.items,
    required this.subtotal,
    required this.total,
    required this.status,
    required this.billDate,
    required this.shareId,
    this.notes,
    this.discountValue = 0,
    this.taxRate = 0,
    this.isShared = false,
    this.sharedByName,
    this.includedInAnalytics = true,
  });

  factory BillModel.fromJson(Map<String, dynamic> json) => BillModel(
    id: json['_id'] ?? json['id'] ?? '',
    billNumber: json['billNumber'] ?? '',
    customerName: json['customerName'] ?? '',
    customerPhone: json['customerPhone'],
    customerAddress: json['customerAddress'],
    items: (json['items'] as List? ?? []).map((i) => BillItemModel.fromJson(i)).toList(),
    subtotal: (json['subtotal'] ?? 0).toDouble(),
    total: (json['total'] ?? 0).toDouble(),
    status: json['status'] ?? 'draft',
    billDate: json['billDate'] != null ? DateTime.parse(json['billDate']) : DateTime.now(),
    shareId: json['shareId'] ?? '',
    notes: json['notes'],
    discountValue: (json['discountValue'] ?? 0).toDouble(),
    taxRate: (json['taxRate'] ?? 0).toDouble(),
    isShared: json['isShared'] == true,
    sharedByName: json['sharedByName'],
    includedInAnalytics: json['includedInAnalytics'] != false,
  );

  Color get statusColor {
    switch (status) {
      case 'paid': return const Color(0xFF10B981);
      case 'overdue': return const Color(0xFFEF4444);
      case 'sent': return const Color(0xFF3B82F6);
      default: return const Color(0xFF94A3B8);
    }
  }
}


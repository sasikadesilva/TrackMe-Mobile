import 'package:hive/hive.dart';
import '../../../../core/constants/app_constants.dart';

part 'harvest_model.g.dart';

@HiveType(typeId: AppConstants.harvestExpenseTypeId)
class HarvestExpenseModel extends HiveObject {
  @HiveField(0) String id;
  @HiveField(1) String label;
  @HiveField(2) double amount;
  @HiveField(3) String? category;

  HarvestExpenseModel({required this.id, required this.label, required this.amount, this.category});

  factory HarvestExpenseModel.fromJson(Map<String, dynamic> json) => HarvestExpenseModel(
    id: json['_id'] ?? '',
    label: json['label'] ?? '',
    amount: (json['amount'] ?? 0).toDouble(),
    category: json['category'],
  );

  Map<String, dynamic> toJson() => {'label': label, 'amount': amount, if (category != null) 'category': category};
}

@HiveType(typeId: AppConstants.harvestTypeId)
class HarvestModel extends HiveObject {
  @HiveField(0) String id;
  @HiveField(1) String cropType;
  @HiveField(2) DateTime harvestDate;
  @HiveField(3) double quantity;
  @HiveField(4) String unit;
  @HiveField(5) double pricePerUnit;
  @HiveField(6) double income;
  @HiveField(7) List<HarvestExpenseModel> expenses;
  @HiveField(8) String? notes;
  @HiveField(9) String? plotName;
  @HiveField(10) String? cropName;

  HarvestModel({
    required this.id,
    required this.cropType,
    required this.harvestDate,
    required this.quantity,
    required this.unit,
    required this.pricePerUnit,
    required this.income,
    required this.expenses,
    this.notes,
    this.plotName,
    this.cropName,
  });

  factory HarvestModel.fromJson(Map<String, dynamic> json) => HarvestModel(
    id: json['_id'] ?? '',
    cropType: json['cropType'] ?? '',
    harvestDate: DateTime.parse(json['harvestDate']),
    quantity: (json['quantity'] ?? 0).toDouble(),
    unit: json['unit'] ?? 'kg',
    pricePerUnit: (json['pricePerUnit'] ?? 0).toDouble(),
    income: (json['income'] ?? 0).toDouble(),
    expenses: (json['expenses'] as List? ?? []).map((e) => HarvestExpenseModel.fromJson(e)).toList(),
    notes: json['notes'],
    plotName: json['plotName'],
    cropName: json['cropName'],
  );

  double get totalExpenses => expenses.fold(0, (s, e) => s + e.amount);
  double get profit => income - totalExpenses;
}

import 'package:hive/hive.dart';
import '../../../../core/constants/app_constants.dart';

part 'reminder_model.g.dart';

@HiveType(typeId: AppConstants.reminderTypeId)
class ReminderModel extends HiveObject {
  @HiveField(0) String id;
  @HiveField(1) String title;
  @HiveField(2) String? description;
  @HiveField(3) DateTime dueDate;
  @HiveField(4) String type;       // document_expiry, payment, service, custom
  @HiveField(5) String status;     // pending, completed, dismissed
  @HiveField(6) String? entityId;
  @HiveField(7) String? entityType;
  @HiveField(8) bool isRecurring;

  ReminderModel({
    required this.id,
    required this.title,
    this.description,
    required this.dueDate,
    required this.type,
    required this.status,
    this.entityId,
    this.entityType,
    this.isRecurring = false,
  });

  factory ReminderModel.fromJson(Map<String, dynamic> json) => ReminderModel(
    id: json['_id'] ?? json['id'] ?? '',
    title: json['title'] ?? '',
    description: json['description'],
    dueDate: DateTime.parse(json['dueDate']),
    type: json['type'] ?? 'custom',
    status: json['status'] ?? 'pending',
    entityId: json['entityId'],
    entityType: json['entityType'],
    isRecurring: json['isRecurring'] ?? false,
  );

  bool get isOverdue => dueDate.isBefore(DateTime.now()) && status == 'pending';
  bool get isDueToday {
    final now = DateTime.now();
    return dueDate.year == now.year && dueDate.month == now.month && dueDate.day == now.day;
  }
}

import 'package:hive/hive.dart';
import '../../../../core/constants/app_constants.dart';

part 'user_model.g.dart';

@HiveType(typeId: AppConstants.userTypeId)
class UserModel extends HiveObject {
  @HiveField(0) String id;
  @HiveField(1) String name;
  @HiveField(2) String email;
  @HiveField(3) String? phone;
  @HiveField(4) String? avatar;
  @HiveField(5) String? fcmToken;
  @HiveField(6) String? currency;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.avatar,
    this.fcmToken,
    this.currency = 'LKR',
  });

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    id: json['_id'] ?? json['id'],
    name: json['name'],
    email: json['email'],
    phone: json['phone'],
    avatar: json['avatar'],
    fcmToken: json['fcmToken'],
    currency: json['settings']?['currency'] ?? 'LKR',
  );
}

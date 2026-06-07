import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:hive/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/services/notification_service.dart';
import '../models/user_model.dart';

class AuthRepository {
  final Dio _dio;
  final Box _userBox;

  AuthRepository(this._dio, this._userBox);

  Future<UserModel> login({required String email, required String password}) async {
    final fcmToken = await NotificationService.getFcmToken();
    final res = await _dio.post('/auth/login', data: {
      'email': email,
      'password': password,
      if (fcmToken != null) 'fcmToken': fcmToken,
    });
    return _handleAuthResponse(res.data);
  }

  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) async {
    final fcmToken = await NotificationService.getFcmToken();
    final res = await _dio.post('/auth/register', data: {
      'name': name,
      'email': email,
      'password': password,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
      if (fcmToken != null) 'fcmToken': fcmToken,
    });
    return _handleAuthResponse(res.data);
  }

  Future<UserModel> loginWithFirebase() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('No Firebase user');

    final idToken = await user.getIdToken();
    final fcmToken = await NotificationService.getFcmToken();

    final res = await _dio.post('/auth/firebase', data: {
      'idToken': idToken,
      if (fcmToken != null) 'fcmToken': fcmToken,
    });
    return _handleAuthResponse(res.data);
  }

  Future<UserModel> getMe() async {
    final res = await _dio.get('/auth/me');
    final user = UserModel.fromJson(res.data['data']['user']);
    await _userBox.put('current_user', user);
    return user;
  }

  Future<UserModel> updateProfile({String? name, String? phone}) async {
    final res = await _dio.patch('/auth/me', data: {
      if (name != null && name.isNotEmpty) 'name': name,
      if (phone != null) 'phone': phone,
    });
    final user = UserModel.fromJson(res.data['data']['user']);
    await _userBox.put('current_user', user);
    return user;
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConstants.tokenKey);
    await prefs.remove(AppConstants.userIdKey);
    await _userBox.delete('current_user');
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
  }

  UserModel? getCachedUser() {
    return _userBox.get('current_user') as UserModel?;
  }

  bool get isLoggedIn {
    return getCachedUser() != null;
  }

  Future<UserModel> _handleAuthResponse(Map<String, dynamic> data) async {
    final token = data['token'] as String;
    final user = UserModel.fromJson(data['data']['user']);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.tokenKey, token);
    await prefs.setString(AppConstants.userIdKey, user.id);
    await _userBox.put('current_user', user);

    return user;
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final dio = ref.watch(dioProvider);
  final box = Hive.box(AppConstants.userBox);
  return AuthRepository(dio, box);
});

class AppConstants {
  AppConstants._();

  // API
  static const String baseUrl = 'http://10.142.74.174:5076/api'; // Android emulator
  // static const String baseUrl = 'http://localhost:5000/api'; // iOS simulator
  // static const String baseUrl = 'https://your-production-api.com/api';

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 30);

  // Hive boxes
  static const String userBox = 'user_box';
  static const String vehicleBox = 'vehicle_box';
  static const String harvestBox = 'harvest_box';
  static const String billBox = 'bill_box';
  static const String workerBox = 'worker_box';
  static const String reminderBox = 'reminder_box';
  static const String inventoryBox = 'inventory_box';
  static const String pendingSyncBox = 'pending_sync_box';
  static const String settingsBox = 'settings_box';

  // Hive type IDs
  static const int userTypeId = 0;
  static const int vehicleTypeId = 1;
  static const int harvestTypeId = 2;
  static const int billTypeId = 3;
  static const int workerTypeId = 4;
  static const int reminderTypeId = 5;
  static const int inventoryTypeId = 6;
  static const int vehicleDocTypeId = 7;
  static const int serviceRecordTypeId = 8;
  static const int billItemTypeId = 9;
  static const int harvestExpenseTypeId = 10;

  // Shared prefs keys
  static const String tokenKey = 'auth_token';
  static const String userIdKey = 'user_id';
  static const String onboardingKey = 'onboarding_done';

  // Notification channels
  static const String reminderChannelId = 'trackme_reminders';
  static const String reminderChannelName = 'TrackMe Reminders';

  // Pagination
  static const int defaultPageSize = 20;

  // Currency
  static const String defaultCurrency = 'LKR';
}

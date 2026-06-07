import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:firebase_core/firebase_core.dart';
import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'core/router/app_router.dart';
import 'features/vehicles/data/models/vehicle_model.dart';
import 'features/billing/data/models/bill_model.dart';
import 'features/agriculture/data/models/harvest_model.dart';
import 'features/workers/data/models/worker_model.dart';
import 'features/reminders/data/models/reminder_model.dart';
import 'features/auth/data/models/user_model.dart';
import 'features/inventory/data/models/inventory_model.dart';
import 'core/services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Hive
  await Hive.initFlutter();

  // Register Hive adapters
  Hive.registerAdapter(UserModelAdapter());
  Hive.registerAdapter(VehicleModelAdapter());
  Hive.registerAdapter(VehicleDocumentModelAdapter());
  Hive.registerAdapter(ServiceRecordModelAdapter());
  Hive.registerAdapter(HarvestModelAdapter());
  Hive.registerAdapter(HarvestExpenseModelAdapter());
  Hive.registerAdapter(BillModelAdapter());
  Hive.registerAdapter(BillItemModelAdapter());
  Hive.registerAdapter(WorkerModelAdapter());
  Hive.registerAdapter(ReminderModelAdapter());
  Hive.registerAdapter(InventoryModelAdapter());

  // Open Hive boxes
  await Future.wait([
    Hive.openBox(AppConstants.userBox),
    Hive.openBox<VehicleModel>(AppConstants.vehicleBox),
    Hive.openBox<HarvestModel>(AppConstants.harvestBox),
    Hive.openBox<BillModel>(AppConstants.billBox),
    Hive.openBox<WorkerModel>(AppConstants.workerBox),
    Hive.openBox<ReminderModel>(AppConstants.reminderBox),
    Hive.openBox<InventoryModel>(AppConstants.inventoryBox),
    Hive.openBox(AppConstants.settingsBox),
    Hive.openBox(AppConstants.pendingSyncBox),
  ]);

  // Firebase
  try {
    await Firebase.initializeApp();
    await NotificationService.initialize();
  } catch (_) {
    // Firebase not configured - continue without push notifications
  }

  runApp(const ProviderScope(child: TrackMeApp()));
}

class TrackMeApp extends ConsumerWidget {
  const TrackMeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'TrackMe',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      routerConfig: router,
    );
  }
}

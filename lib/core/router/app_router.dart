import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/auth/presentation/pages/splash_page.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/vehicles/presentation/pages/vehicles_list_page.dart';
import '../../features/vehicles/presentation/pages/vehicle_detail_page.dart';
import '../../features/vehicles/presentation/pages/add_vehicle_page.dart';
import '../../features/vehicles/presentation/pages/add_service_page.dart';
import '../../features/vehicles/presentation/pages/add_document_page.dart';
import '../../features/vehicles/presentation/pages/vehicle_transfer_scanner_page.dart';
import '../../features/billing/presentation/pages/billing_list_page.dart';
import '../../features/billing/presentation/pages/create_bill_page.dart';
import '../../features/billing/presentation/pages/bill_detail_page.dart';
import '../../features/agriculture/presentation/pages/agriculture_dashboard_page.dart';
import '../../features/agriculture/presentation/pages/add_harvest_page.dart';
import '../../features/workers/presentation/pages/workers_list_page.dart';
import '../../features/workers/presentation/pages/add_worker_page.dart';
import '../../features/workers/presentation/pages/worker_detail_page.dart';
import '../../features/reminders/presentation/pages/reminders_page.dart';
import '../../features/analytics/presentation/pages/analytics_page.dart';
import '../../features/inventory/presentation/pages/inventory_list_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import '../../shared/widgets/main_shell.dart';
import '../../features/auth/presentation/bloc/auth_notifier.dart';

class _RouterNotifier extends ChangeNotifier {
  final Ref _ref;
  late AuthState _authState;

  _RouterNotifier(this._ref) {
    _authState = _ref.read(authNotifierProvider);
    _ref.listen<AuthState>(authNotifierProvider, (_, next) {
      _authState = next;
      notifyListeners();
    });
  }

  String? redirect(BuildContext context, GoRouterState state) {
    final isAuth = _authState.maybeWhen(
      authenticated: (_) => true,
      orElse: () => false,
    );
    final isLoading = _authState.maybeWhen(
      initial: () => true,
      loading: () => true,
      orElse: () => false,
    );
    final loc = state.matchedLocation;

    if (isLoading) return loc == '/splash' ? null : '/splash';
    if (!isAuth) return (loc == '/login' || loc == '/register') ? null : '/login';
    if (isAuth && (loc == '/splash' || loc == '/login' || loc == '/register')) return '/';
    return null;
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final notifier = _RouterNotifier(ref);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: notifier,
    redirect: notifier.redirect,
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashPage()),
      GoRoute(path: '/login', builder: (_, __) => const LoginPage()),
      GoRoute(path: '/register', builder: (_, __) => const RegisterPage()),

      // Main shell with bottom nav
      ShellRoute(
        builder: (context, state, child) => MainShell(child: child),
        routes: [
          GoRoute(path: '/', builder: (_, __) => const HomePage()),
          GoRoute(path: '/analytics', builder: (_, __) => const AnalyticsPage()),
          GoRoute(path: '/reminders', builder: (_, __) => const RemindersPage()),

          // Vehicles
          GoRoute(
            path: '/vehicles',
            builder: (_, __) => const VehiclesListPage(),
            routes: [
              GoRoute(path: 'add', builder: (_, __) => const AddVehiclePage()),
              GoRoute(path: 'scan-transfer', builder: (_, __) => const VehicleTransferScannerPage()),
              GoRoute(
                path: ':id',
                builder: (_, state) => VehicleDetailPage(vehicleId: state.pathParameters['id']!),
                routes: [
                  GoRoute(path: 'service/add', builder: (_, state) => AddServicePage(vehicleId: state.pathParameters['id']!)),
                  GoRoute(path: 'document/add', builder: (_, state) => AddDocumentPage(vehicleId: state.pathParameters['id']!)),
                ],
              ),
            ],
          ),

          // Billing
          GoRoute(
            path: '/billing',
            builder: (_, __) => const BillingListPage(),
            routes: [
              GoRoute(path: 'create', builder: (_, __) => const CreateBillPage()),
              GoRoute(
                path: ':id',
                builder: (_, state) => BillDetailPage(billId: state.pathParameters['id']!),
              ),
            ],
          ),

          // Agriculture
          GoRoute(
            path: '/agriculture',
            builder: (_, __) => const AgricultureDashboardPage(),
            routes: [
              GoRoute(path: 'harvest/add', builder: (_, __) => const AddHarvestPage()),
            ],
          ),

          // Workers
          GoRoute(
            path: '/workers',
            builder: (_, __) => const WorkersListPage(),
            routes: [
              GoRoute(path: 'add', builder: (_, __) => const AddWorkerPage()),
              GoRoute(
                path: ':id',
                builder: (_, state) => WorkerDetailPage(workerId: state.pathParameters['id']!),
              ),
            ],
          ),

          // Inventory
          GoRoute(path: '/inventory', builder: (_, __) => const InventoryListPage()),

          // Settings
          GoRoute(path: '/settings', builder: (_, __) => const SettingsPage()),
        ],
      ),
    ],
  );
});

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../data/models/vehicle_model.dart';
import '../../data/repositories/vehicle_repository.dart';

class VehiclesListPage extends ConsumerWidget {
  const VehiclesListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vehiclesAsync = ref.watch(vehiclesNotifierProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('My Vehicles'),
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_scanner_rounded),
            tooltip: 'Scan to Receive Vehicle',
            onPressed: () => context.push('/vehicles/scan-transfer'),
          ),
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: () => context.push('/vehicles/add'),
          ),
        ],
      ),
      body: vehiclesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (vehicles) {
          if (vehicles.isEmpty) {
            return EmptyState(
              icon: Icons.directions_car_outlined,
              title: 'No vehicles yet',
              subtitle: 'Add your first vehicle to start tracking documents and service history',
              buttonLabel: 'Add Vehicle',
              onButton: () => context.push('/vehicles/add'),
            );
          }
          return RefreshIndicator(
            onRefresh: () => ref.read(vehiclesNotifierProvider.notifier).refresh(),
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: vehicles.length,
              itemBuilder: (_, i) => _VehicleCard(vehicle: vehicles[i]),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/vehicles/add'),
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Add Vehicle', style: TextStyle(color: Colors.white, fontFamily: 'Poppins', fontWeight: FontWeight.w600)),
      ),
    );
  }
}

class _VehicleCard extends StatelessWidget {
  final VehicleModel vehicle;
  const _VehicleCard({required this.vehicle});

  Color get _typeColor {
    switch (vehicle.vehicleType) {
      case 'motorcycle': return AppColors.warning;
      case 'truck': return AppColors.error;
      default: return AppColors.vehicleColor;
    }
  }

  @override
  Widget build(BuildContext context) {
    final expiringCount = vehicle.expiringDocuments.length;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: expiringCount > 0 ? AppColors.warning.withOpacity(0.5) : AppColors.border,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push('/vehicles/${vehicle.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 52, height: 52,
                decoration: BoxDecoration(
                  color: _typeColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.directions_car_rounded, color: _typeColor, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(vehicle.displayName, style: AppTextStyles.h4),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        _chip(vehicle.plateNumber, AppColors.textSecondary),
                        const SizedBox(width: 6),
                        if (vehicle.fuelType != null)
                          _chip(vehicle.fuelType!.replaceAll('_', ' '), AppColors.textHint),
                      ],
                    ),
                    if (vehicle.currentMileage > 0) ...[
                      const SizedBox(height: 4),
                      Text(
                        '${AppFormatters.number(vehicle.currentMileage)} km',
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (expiringCount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.warningLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.warning_amber_rounded, size: 12, color: AppColors.warning),
                          const SizedBox(width: 4),
                          Text('$expiringCount expiring', style: const TextStyle(fontSize: 11, color: AppColors.warning, fontWeight: FontWeight.w600, fontFamily: 'Poppins')),
                        ],
                      ),
                    ),
                  const SizedBox(height: 8),
                  Text(
                    AppFormatters.currency(vehicle.totalMaintenanceCost),
                    style: AppTextStyles.caption,
                  ),
                  Text('total cost', style: AppTextStyles.caption),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(4),
      border: Border.all(color: AppColors.border),
    ),
    child: Text(label, style: TextStyle(fontSize: 11, color: color, fontFamily: 'Poppins')),
  );
}

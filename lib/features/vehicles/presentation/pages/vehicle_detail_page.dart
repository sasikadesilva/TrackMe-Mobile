import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/services/qr_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/qr_share_sheet.dart';
import '../../data/models/vehicle_model.dart';
import '../../data/repositories/vehicle_repository.dart';

class VehicleDetailPage extends ConsumerWidget {
  final String vehicleId;
  const VehicleDetailPage({super.key, required this.vehicleId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vehicleAsync = ref.watch(vehicleDetailProvider(vehicleId));

    return vehicleAsync.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('Error: $e'))),
      data: (vehicle) {
        if (vehicle == null) return const Scaffold(body: Center(child: Text('Vehicle not found')));
        return _VehicleDetailView(vehicle: vehicle);
      },
    );
  }
}

class _VehicleDetailView extends ConsumerStatefulWidget {
  final VehicleModel vehicle;
  const _VehicleDetailView({required this.vehicle});

  @override
  ConsumerState<_VehicleDetailView> createState() => _VehicleDetailViewState();
}

class _VehicleDetailViewState extends ConsumerState<_VehicleDetailView>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.vehicle;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: NestedScrollView(
        headerSliverBuilder: (context, _) => [
          SliverAppBar(
            expandedHeight: 200,
            floating: false,
            pinned: true,
            backgroundColor: AppColors.vehicleColor,
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.vehicleColor, Color(0xFF4F46E5)],
                  ),
                ),
                child: SafeArea(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 32),
                      const Icon(Icons.directions_car_rounded, size: 56, color: Colors.white70),
                      const SizedBox(height: 8),
                      Text(v.displayName, style: const TextStyle(
                        fontFamily: 'Poppins', fontSize: 20,
                        fontWeight: FontWeight.w700, color: Colors.white,
                      )),
                      Text(v.plateNumber, style: const TextStyle(
                        fontFamily: 'Poppins', fontSize: 14, color: Colors.white70,
                      )),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              // QR share / transfer button
              IconButton(
                icon: const Icon(Icons.qr_code_rounded, color: Colors.white),
                tooltip: 'Share / Transfer via QR',
                onPressed: () async {
                  final svc = QRService(ref.read(dioProvider));
                  await showModalBottomSheet(
                    context: context,
                    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                    builder: (_) => _VehicleQROptions(vehicleId: v.id, vehicleName: '${v.year} ${v.make} ${v.model}', svc: svc),
                  );
                },
              ),
              PopupMenuButton(
                icon: const Icon(Icons.more_vert, color: Colors.white),
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'edit', child: Text('Edit Vehicle')),
                  const PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: AppColors.error))),
                ],
                onSelected: (val) async {
                  if (val == 'delete') {
                    final ok = await showConfirmDialog(
                      context,
                      title: 'Delete Vehicle',
                      message: 'This will remove the vehicle and all its data.',
                    );
                    if (ok && context.mounted) {
                      await ref.read(vehiclesNotifierProvider.notifier).delete(v.id);
                      if (context.mounted) context.go('/vehicles');
                    }
                  }
                },
              ),
            ],
            bottom: TabBar(
              controller: _tabs,
              indicatorColor: Colors.white,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white60,
              labelStyle: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 13),
              tabs: const [
                Tab(text: 'Documents'),
                Tab(text: 'Services'),
                Tab(text: 'Overview'),
              ],
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabs,
          children: [
            _DocumentsTab(vehicle: v),
            _ServicesTab(vehicle: v),
            _OverviewTab(vehicle: v),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.vehicleColor,
        onPressed: () {
          showModalBottomSheet(
            context: context,
            builder: (_) => SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    leading: const Icon(Icons.build_outlined),
                    title: const Text('Add Service Record'),
                    onTap: () {
                      Navigator.pop(context);
                      context.push('/vehicles/${v.id}/service/add');
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.description_outlined),
                    title: const Text('Add Document'),
                    onTap: () {
                      Navigator.pop(context);
                      context.push('/vehicles/${v.id}/document/add');
                    },
                  ),
                ],
              ),
            ),
          );
        },
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}

class _DocumentsTab extends StatelessWidget {
  final VehicleModel vehicle;
  const _DocumentsTab({required this.vehicle});

  Color _expiryColor(DateTime? expiry) {
    if (expiry == null) return AppColors.textHint;
    final days = expiry.difference(DateTime.now()).inDays;
    if (days < 0) return AppColors.error;
    if (days < 30) return AppColors.warning;
    return AppColors.secondary;
  }

  @override
  Widget build(BuildContext context) {
    if (vehicle.documents.isEmpty) {
      return EmptyState(
        icon: Icons.description_outlined,
        title: 'No documents',
        subtitle: 'Add insurance, revenue license, and other documents',
        buttonLabel: 'Add Document',
        onButton: () => context.push('/vehicles/${vehicle.id}/document/add'),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: vehicle.documents.length,
      itemBuilder: (_, i) {
        final doc = vehicle.documents[i];
        final color = _expiryColor(doc.expiryDate);
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.cardBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.description_rounded, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(doc.name, style: AppTextStyles.h4),
                    Text(doc.type.replaceAll('_', ' '), style: AppTextStyles.caption),
                    if (doc.expiryDate != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        AppFormatters.expiryCountdown(doc.expiryDate!),
                        style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600, fontFamily: 'Poppins'),
                      ),
                    ],
                  ],
                ),
              ),
              if (doc.fileUrl != null)
                Icon(Icons.attach_file_rounded, size: 18, color: AppColors.textHint),
            ],
          ),
        );
      },
    );
  }
}

class _ServicesTab extends StatelessWidget {
  final VehicleModel vehicle;
  const _ServicesTab({required this.vehicle});

  @override
  Widget build(BuildContext context) {
    final services = [...vehicle.services]
      ..sort((a, b) => b.date.compareTo(a.date));

    if (services.isEmpty) {
      return EmptyState(
        icon: Icons.build_outlined,
        title: 'No service records',
        subtitle: 'Track oil changes, tire rotations, and other maintenance',
        buttonLabel: 'Add Service',
        onButton: () => context.push('/vehicles/${vehicle.id}/service/add'),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: services.length,
      itemBuilder: (_, i) {
        final s = services[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.cardBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.build_rounded, color: AppColors.primary, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.description, style: AppTextStyles.h4),
                    if (s.serviceType != null)
                      Text(s.serviceType!.replaceAll('_', ' '), style: AppTextStyles.caption),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.calendar_today_outlined, size: 12, color: AppColors.textHint),
                        const SizedBox(width: 4),
                        Text(AppFormatters.date(s.date), style: AppTextStyles.caption),
                        if (s.mileage != null) ...[
                          const SizedBox(width: 12),
                          const Icon(Icons.speed_outlined, size: 12, color: AppColors.textHint),
                          const SizedBox(width: 4),
                          Text('${AppFormatters.number(s.mileage!)} km', style: AppTextStyles.caption),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              Text(
                AppFormatters.currency(s.cost),
                style: AppTextStyles.h4.copyWith(color: AppColors.primary),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _OverviewTab extends StatelessWidget {
  final VehicleModel vehicle;
  const _OverviewTab({required this.vehicle});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _infoCard('Vehicle Details', [
            _row('Make', vehicle.make),
            _row('Model', vehicle.model),
            _row('Year', vehicle.year.toString()),
            _row('Plate', vehicle.plateNumber),
            if (vehicle.color != null) _row('Color', vehicle.color!),
            if (vehicle.fuelType != null) _row('Fuel Type', vehicle.fuelType!.replaceAll('_', ' ')),
            _row('Current Mileage', '${AppFormatters.number(vehicle.currentMileage)} km'),
          ]),
          const SizedBox(height: 12),
          _infoCard('Maintenance Summary', [
            _row('Total Services', vehicle.services.length.toString()),
            _row('Total Cost', AppFormatters.currency(vehicle.totalMaintenanceCost)),
            _row('Documents', vehicle.documents.length.toString()),
            _row('Expiring Soon', vehicle.expiringDocuments.length.toString()),
          ]),
        ],
      ),
    );
  }

  Widget _infoCard(String title, List<Widget> rows) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.cardBg,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppTextStyles.h4),
        const SizedBox(height: 12),
        const Divider(height: 1),
        const SizedBox(height: 8),
        ...rows,
      ],
    ),
  );

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTextStyles.body2),
        Text(value, style: AppTextStyles.body1.copyWith(fontWeight: FontWeight.w600)),
      ],
    ),
  );
}

// ─── QR Options bottom sheet ──────────────────────────────────────────────────

class _VehicleQROptions extends ConsumerStatefulWidget {
  final String vehicleId;
  final String vehicleName;
  final QRService svc;
  const _VehicleQROptions({required this.vehicleId, required this.vehicleName, required this.svc});

  @override
  ConsumerState<_VehicleQROptions> createState() => _VehicleQROptionsState();
}

class _VehicleQROptionsState extends ConsumerState<_VehicleQROptions> {
  bool _loadingTransfer = false;
  bool _loadingShare = false;

  Future<void> _generate(String kind) async {
    setState(() {
      if (kind == 'transfer') _loadingTransfer = true;
      else _loadingShare = true;
    });
    try {
      final result = kind == 'transfer'
          ? await widget.svc.generateVehicleTransferQR(widget.vehicleId)
          : await widget.svc.generateVehicleShareQR(widget.vehicleId);
      if (!mounted) return;
      Navigator.pop(context);
      await showQrShareSheet(
        context,
        token: result.token,
        type: result.type,
        expiresAt: result.expiresAt,
        title: widget.vehicleName,
        subtitle: kind == 'transfer' ? 'Scan to transfer ownership' : 'Scan to view vehicle info',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed: $e'), backgroundColor: AppColors.error),
      );
    } finally {
      if (mounted) setState(() { _loadingTransfer = false; _loadingShare = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom + 24, top: 16, left: 24, right: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 36, height: 4, decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 20),
          Text('Vehicle QR Options', style: AppTextStyles.h3),
          const SizedBox(height: 8),
          Text(widget.vehicleName, style: AppTextStyles.body2),
          const SizedBox(height: 24),
          _QROptionTile(
            icon: Icons.swap_horiz_rounded,
            color: AppColors.error,
            title: 'Generate Transfer QR',
            subtitle: 'Single-use • 15 min • Transfers ownership permanently',
            loading: _loadingTransfer,
            onTap: () => _generate('transfer'),
          ),
          const SizedBox(height: 12),
          _QROptionTile(
            icon: Icons.share_rounded,
            color: AppColors.vehicleColor,
            title: 'Generate Share QR',
            subtitle: 'Multi-use • 7 days • View-only vehicle info',
            loading: _loadingShare,
            onTap: () => _generate('share'),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _QROptionTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final bool loading;
  final VoidCallback onTap;
  const _QROptionTile({required this.icon, required this.color, required this.title, required this.subtitle, required this.loading, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: loading ? null : onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Row(
          children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
              child: loading
                  ? Padding(padding: const EdgeInsets.all(10), child: CircularProgressIndicator(strokeWidth: 2, color: color))
                  : Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.h4.copyWith(color: color)),
                const SizedBox(height: 2),
                Text(subtitle, style: AppTextStyles.caption),
              ],
            )),
            Icon(Icons.chevron_right_rounded, color: color.withOpacity(0.5)),
          ],
        ),
      ),
    );
  }
}

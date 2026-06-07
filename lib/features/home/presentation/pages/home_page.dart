import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../auth/presentation/bloc/auth_notifier.dart';
import '../../../inventory/data/repositories/inventory_repository.dart';

final dashboardProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final dio = ref.watch(dioProvider);
  final res = await dio.get('/analytics/dashboard');
  return res.data['data'];
});

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final dashAsync = ref.watch(dashboardProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: dashAsync.when(
        loading: () => const _LoadingView(),
        error: (_, __) => _OfflineView(name: user?.name ?? 'User'),
        data: (data) => _HomeBody(data: data, name: user?.name ?? 'User'),
      ),
    );
  }
}

// ── Loading ──────────────────────────────────────────────────────────────────

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return const CustomScrollView(
      slivers: [
        SliverFillRemaining(
          child: Center(child: CircularProgressIndicator()),
        ),
      ],
    );
  }
}

// ── Offline view ─────────────────────────────────────────────────────────────

class _OfflineView extends StatelessWidget {
  final String name;
  const _OfflineView({required this.name});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          _HomeHeader(name: name),
          Expanded(
            child: Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.wifi_off_outlined, size: 48, color: AppColors.textHint),
                const SizedBox(height: 12),
                const Text('Offline', style: AppTextStyles.h3),
                const SizedBox(height: 4),
                const Text('Showing cached data', style: AppTextStyles.body2),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Main body ─────────────────────────────────────────────────────────────────

class _HomeBody extends ConsumerWidget {
  final Map<String, dynamic> data;
  final String name;
  const _HomeBody({required this.data, required this.name});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vehicles = data['vehicles'] ?? {};
    final billing = data['billing'] ?? {};
    final agri = data['agriculture'] ?? {};
    final reminders = data['reminders'] ?? {};
    final inventoryAsync = ref.watch(inventoryNotifierProvider);

    final recentBills = (billing['recentBills'] as List?) ?? [];
    final pendingBills = billing['pendingBills'] ?? 0;
    final monthlyRevenue = (billing['monthlyRevenue'] ?? 0).toDouble();
    final billCount = billing['billCount'] ?? 0;
    final expiringCount = vehicles['expiringCount'] ?? 0;
    final overdueCount = reminders['overdueCount'] ?? 0;
    final upcomingReminders = (reminders['upcoming'] as List?) ?? [];

    final lowStockItems = inventoryAsync.whenOrNull(
      data: (items) => items.where((i) => i.isLowStock && i.isActive).toList(),
    ) ?? [];

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: SafeArea(
            bottom: false,
            child: Column(children: [
              _HomeHeader(name: name),
              const SizedBox(height: 4),
            ]),
          ),
        ),

        // Revenue hero card
        SliverToBoxAdapter(
          child: _RevenueCard(
            monthlyRevenue: monthlyRevenue,
            billCount: billCount,
            pendingBills: pendingBills,
            agriProfit: (agri['monthlyProfit'] ?? 0).toDouble(),
          ),
        ),

        // Alert banners
        if (expiringCount > 0 || overdueCount > 0)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Column(children: [
                if (expiringCount > 0)
                  _AlertChip(
                    icon: Icons.warning_amber_rounded,
                    message: '$expiringCount vehicle doc(s) expiring soon',
                    color: AppColors.warning,
                    bg: AppColors.warningLight,
                    onTap: () => context.push('/vehicles'),
                  ),
                if (overdueCount > 0) ...[
                  if (expiringCount > 0) const SizedBox(height: 8),
                  _AlertChip(
                    icon: Icons.notification_important_outlined,
                    message: '$overdueCount overdue reminder(s)',
                    color: AppColors.error,
                    bg: AppColors.errorLight,
                    onTap: () => context.push('/reminders'),
                  ),
                ],
              ]),
            ),
          ),

        // Stats row
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Row(children: [
              Expanded(
                child: _MiniStatCard(
                  label: 'Vehicles',
                  value: (vehicles['total'] ?? 0).toString(),
                  icon: Icons.directions_car_rounded,
                  color: AppColors.vehicleColor,
                  bg: AppColors.vehicleLight,
                  onTap: () => context.push('/vehicles'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MiniStatCard(
                  label: 'Harvests',
                  value: (agri['harvestCount'] ?? 0).toString(),
                  icon: Icons.eco_rounded,
                  color: AppColors.agriColor,
                  bg: AppColors.agriLight,
                  onTap: () => context.push('/agriculture'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MiniStatCard(
                  label: 'Workers',
                  value: (data['workers']?['total'] ?? 0).toString(),
                  icon: Icons.people_rounded,
                  color: AppColors.workerColor,
                  bg: AppColors.workerLight,
                  onTap: () => context.push('/workers'),
                ),
              ),
            ]),
          ),
        ),

        // Quick actions
        SliverToBoxAdapter(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SizedBox(height: 20),
            _SectionHeader(title: 'Quick Actions'),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(children: [
                _QuickAction(icon: Icons.add_circle_rounded, label: 'New Bill', color: AppColors.billingColor, onTap: () => context.push('/billing/create')),
                _QuickAction(icon: Icons.directions_car_rounded, label: 'Add Vehicle', color: AppColors.vehicleColor, onTap: () => context.push('/vehicles/add')),
                _QuickAction(icon: Icons.eco_rounded, label: 'Add Harvest', color: AppColors.agriColor, onTap: () => context.push('/agriculture/harvest/add')),
                _QuickAction(icon: Icons.inventory_2_rounded, label: 'Inventory', color: const Color(0xFF8B5CF6), onTap: () => context.push('/inventory')),
                _QuickAction(icon: Icons.analytics_rounded, label: 'Analytics', color: AppColors.primary, onTap: () => context.push('/analytics')),
              ]),
            ),
          ]),
        ),

        // Low stock alert
        if (lowStockItems.isNotEmpty)
          SliverToBoxAdapter(
            child: _LowStockWidget(items: lowStockItems),
          ),

        // Recent bills
        if (recentBills.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
              child: Row(children: [
                Expanded(child: Text('Recent Bills', style: AppTextStyles.h4)),
                GestureDetector(
                  onTap: () => context.push('/billing'),
                  child: Text('See all', style: AppTextStyles.label.copyWith(color: AppColors.primary)),
                ),
              ]),
            ),
          ),
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, i) => _RecentBillCard(bill: recentBills[i], onTap: () => context.push('/billing/${recentBills[i]['_id']}')),
              childCount: recentBills.length.clamp(0, 5),
            ),
          ),
        ],

        // Upcoming reminders
        if (upcomingReminders.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
              child: Row(children: [
                Expanded(child: Text('Upcoming Reminders', style: AppTextStyles.h4)),
                GestureDetector(
                  onTap: () => context.push('/reminders'),
                  child: Text('See all', style: AppTextStyles.label.copyWith(color: AppColors.primary)),
                ),
              ]),
            ),
          ),
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, i) => _ReminderItem(reminder: upcomingReminders[i]),
              childCount: upcomingReminders.length.clamp(0, 3),
            ),
          ),
        ],

        const SliverToBoxAdapter(child: SizedBox(height: 100)),
      ],
    );
  }
}

// ── Header ────────────────────────────────────────────────────────────────────

class _HomeHeader extends ConsumerWidget {
  final String name;
  const _HomeHeader({required this.name});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hour = DateTime.now().hour;
    final greeting = hour < 12 ? 'Good morning' : hour < 17 ? 'Good afternoon' : 'Good evening';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'U';

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 16, 0),
      child: Row(
        children: [
          // Avatar
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, Color(0xFF8B5CF6)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Text(
              initial,
              style: const TextStyle(
                fontFamily: 'Poppins',
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(greeting, style: AppTextStyles.caption),
                Text(
                  name.split(' ').first,
                  style: AppTextStyles.h3.copyWith(height: 1.2),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => context.push('/reminders'),
            icon: const Icon(Icons.notifications_outlined, size: 22),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.cardBg,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppColors.border)),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.settings_outlined, size: 22),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.cardBg,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppColors.border)),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Revenue hero card ─────────────────────────────────────────────────────────

class _RevenueCard extends StatelessWidget {
  final double monthlyRevenue;
  final int billCount;
  final int pendingBills;
  final double agriProfit;

  const _RevenueCard({
    required this.monthlyRevenue,
    required this.billCount,
    required this.pendingBills,
    required this.agriProfit,
  });

  @override
  Widget build(BuildContext context) {
    final month = _monthName(DateTime.now().month);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E3A8A), Color(0xFF2563EB), Color(0xFF6366F1)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.35),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '$month Revenue',
                style: const TextStyle(fontFamily: 'Poppins', color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w500),
              ),
            ),
            const Spacer(),
            const Icon(Icons.trending_up_rounded, color: Colors.white70, size: 18),
          ]),
          const SizedBox(height: 10),
          Text(
            AppFormatters.currency(monthlyRevenue),
            style: const TextStyle(fontFamily: 'Poppins', color: Colors.white, fontSize: 28, fontWeight: FontWeight.w700, height: 1.1),
          ),
          const SizedBox(height: 16),
          const Divider(color: Colors.white24, height: 1),
          const SizedBox(height: 14),
          Row(children: [
            _RevStat(label: 'Bills', value: billCount.toString(), icon: Icons.receipt_long_rounded),
            const SizedBox(width: 24),
            _RevStat(
              label: 'Pending',
              value: pendingBills.toString(),
              icon: Icons.pending_actions_rounded,
              highlight: pendingBills > 0,
            ),
            const SizedBox(width: 24),
            _RevStat(
              label: 'Agri Profit',
              value: AppFormatters.compactCurrency(agriProfit),
              icon: Icons.eco_rounded,
            ),
          ]),
        ],
      ),
    );
  }

  static String _monthName(int month) {
    const names = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return names[month - 1];
  }
}

class _RevStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final bool highlight;

  const _RevStat({required this.label, required this.value, required this.icon, this.highlight = false});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(icon, size: 12, color: Colors.white60),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontFamily: 'Poppins', color: Colors.white60, fontSize: 11)),
      ]),
      const SizedBox(height: 2),
      Text(
        value,
        style: TextStyle(
          fontFamily: 'Poppins',
          color: highlight ? const Color(0xFFFCA5A5) : Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    ]);
  }
}

// ── Mini stat card ────────────────────────────────────────────────────────────

class _MiniStatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color bg;
  final VoidCallback onTap;

  const _MiniStatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.bg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(height: 10),
          Text(value, style: AppTextStyles.h3.copyWith(fontSize: 20)),
          const SizedBox(height: 2),
          Text(label, style: AppTextStyles.caption),
        ]),
      ),
    );
  }
}

// ── Alert chip ────────────────────────────────────────────────────────────────

class _AlertChip extends StatelessWidget {
  final IconData icon;
  final String message;
  final Color color;
  final Color bg;
  final VoidCallback onTap;

  const _AlertChip({required this.icon, required this.message, required this.color, required this.bg, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(child: Text(message, style: TextStyle(fontFamily: 'Poppins', fontSize: 12.5, color: color, fontWeight: FontWeight.w500))),
          Icon(Icons.chevron_right_rounded, size: 16, color: color),
        ]),
      ),
    );
  }
}

// ── Quick action ──────────────────────────────────────────────────────────────

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickAction({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 88,
        margin: const EdgeInsets.only(right: 10),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(fontFamily: 'Poppins', fontSize: 10.5, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
            textAlign: TextAlign.center,
            maxLines: 2,
          ),
        ]),
      ),
    );
  }
}

// ── Section header ────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _SectionHeader({required this.title, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(children: [
        Expanded(child: Text(title, style: AppTextStyles.h4)),
        if (actionLabel != null)
          GestureDetector(
            onTap: onAction,
            child: Text(actionLabel!, style: AppTextStyles.label.copyWith(color: AppColors.primary)),
          ),
      ]),
    );
  }
}

// ── Low stock widget ──────────────────────────────────────────────────────────

class _LowStockWidget extends StatelessWidget {
  final List items;
  const _LowStockWidget({required this.items});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 20),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(children: [
          Expanded(
            child: Row(children: [
              Container(
                width: 8, height: 8,
                decoration: const BoxDecoration(color: AppColors.warning, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text('Low Stock Alert', style: AppTextStyles.h4),
            ]),
          ),
          GestureDetector(
            onTap: () => context.push('/inventory'),
            child: Text('Manage', style: AppTextStyles.label.copyWith(color: AppColors.primary)),
          ),
        ]),
      ),
      const SizedBox(height: 10),
      SizedBox(
        height: 72,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: items.length.clamp(0, 8),
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (context, i) {
            final item = items[i];
            return GestureDetector(
              onTap: () => context.push('/inventory'),
              child: Container(
                width: 120,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.warningLight,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.warning.withOpacity(0.3)),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    item.name,
                    style: const TextStyle(fontFamily: 'Poppins', fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${AppFormatters.decimal(item.quantity, digits: 1)} ${item.unit} left',
                    style: const TextStyle(fontFamily: 'Poppins', fontSize: 11, color: AppColors.warning),
                  ),
                ]),
              ),
            );
          },
        ),
      ),
    ]);
  }
}

// ── Recent bill card ──────────────────────────────────────────────────────────

class _RecentBillCard extends StatelessWidget {
  final Map bill;
  final VoidCallback onTap;

  const _RecentBillCard({required this.bill, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final status = bill['status'] as String? ?? 'draft';
    final amount = (bill['total'] ?? 0).toDouble();
    final customer = bill['customerName'] ?? 'Customer';
    final date = DateTime.tryParse(bill['createdAt'] ?? '');

    final statusColor = switch (status) {
      'paid' => AppColors.secondary,
      'pending' => AppColors.warning,
      'overdue' => AppColors.error,
      _ => AppColors.textHint,
    };
    final statusBg = switch (status) {
      'paid' => AppColors.secondaryLight,
      'pending' => AppColors.warningLight,
      'overdue' => AppColors.errorLight,
      _ => AppColors.background,
    };

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: AppColors.billingLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.receipt_long_rounded, color: AppColors.billingColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(customer, style: AppTextStyles.body1.copyWith(fontWeight: FontWeight.w600, height: 1.2)),
            if (date != null)
              Text(AppFormatters.relativeDate(date), style: AppTextStyles.caption),
          ])),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(
              AppFormatters.compactCurrency(amount),
              style: AppTextStyles.body1.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(20)),
              child: Text(
                status.toUpperCase(),
                style: TextStyle(fontFamily: 'Poppins', fontSize: 10, fontWeight: FontWeight.w600, color: statusColor),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}

// ── Reminder item ─────────────────────────────────────────────────────────────

class _ReminderItem extends StatelessWidget {
  final Map reminder;
  const _ReminderItem({required this.reminder});

  @override
  Widget build(BuildContext context) {
    final dueDate = DateTime.tryParse(reminder['dueDate'] ?? '');
    final isOverdue = dueDate != null && dueDate.isBefore(DateTime.now());
    final color = isOverdue ? AppColors.error : AppColors.primary;
    final bg = isOverdue ? AppColors.errorLight : AppColors.primaryLight;

    return GestureDetector(
      onTap: () => context.push('/reminders'),
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
            child: Icon(Icons.notifications_rounded, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(reminder['title'] ?? '', style: AppTextStyles.body1.copyWith(fontWeight: FontWeight.w600, height: 1.2)),
            if (dueDate != null)
              Text(
                AppFormatters.relativeDate(dueDate),
                style: TextStyle(fontFamily: 'Poppins', fontSize: 12, color: isOverdue ? AppColors.error : AppColors.textHint),
              ),
          ])),
          Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textHint),
        ]),
      ),
    );
  }
}

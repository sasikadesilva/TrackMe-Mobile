import 'package:dio/dio.dart';
import 'package:hive/hive.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/network/connectivity_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../data/models/reminder_model.dart';

// ── Repository ────────────────────────────────────────────────────────────────
class ReminderRepository {
  final Dio _dio;
  final Box<ReminderModel> _box;
  final bool _isOnline;

  ReminderRepository(this._dio, this._box, this._isOnline);

  Future<List<ReminderModel>> getReminders({String? status}) async {
    if (_isOnline) {
      try {
        final res = await _dio.get('/reminders', queryParameters: {
          if (status != null) 'status': status,
          'limit': 50,
        });
        final reminders = (res.data['data'] as List).map((r) => ReminderModel.fromJson(r)).toList();
        for (final r in reminders) await _box.put(r.id, r);
        return reminders;
      } catch (_) {}
    }
    return _box.values.toList()..sort((a, b) => a.dueDate.compareTo(b.dueDate));
  }

  Future<ReminderModel> createReminder(Map<String, dynamic> data) async {
    final res = await _dio.post('/reminders', data: data);
    final r = ReminderModel.fromJson(res.data['data']);
    await _box.put(r.id, r);
    return r;
  }

  Future<void> updateStatus(String id, String status) async {
    await _dio.patch('/reminders/$id/status', data: {'status': status});
    final cached = _box.get(id);
    if (cached != null) {
      cached.status = status;
      await cached.save();
    }
  }

  Future<void> deleteReminder(String id) async {
    await _dio.delete('/reminders/$id');
    await _box.delete(id);
  }
}

final reminderRepositoryProvider = Provider<ReminderRepository>((ref) => ReminderRepository(
  ref.watch(dioProvider),
  Hive.box<ReminderModel>(AppConstants.reminderBox),
  ref.watch(isOnlineProvider),
));

class RemindersNotifier extends AsyncNotifier<List<ReminderModel>> {
  @override
  Future<List<ReminderModel>> build() async =>
      ref.watch(reminderRepositoryProvider).getReminders(status: 'pending');

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(reminderRepositoryProvider).getReminders(status: 'pending'),
    );
  }

  Future<void> complete(String id) async {
    await ref.read(reminderRepositoryProvider).updateStatus(id, 'completed');
    await refresh();
  }

  Future<void> dismiss(String id) async {
    await ref.read(reminderRepositoryProvider).updateStatus(id, 'dismissed');
    await refresh();
  }

  Future<void> create(Map<String, dynamic> data) async {
    await ref.read(reminderRepositoryProvider).createReminder(data);
    await refresh();
  }
}

final remindersNotifierProvider =
    AsyncNotifierProvider<RemindersNotifier, List<ReminderModel>>(RemindersNotifier.new);

// ── Reminders Page ────────────────────────────────────────────────────────────
class RemindersPage extends ConsumerWidget {
  const RemindersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final remindersAsync = ref.watch(remindersNotifierProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reminders'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: () => _showAddReminderSheet(context, ref),
          ),
        ],
      ),
      body: remindersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (reminders) {
          if (reminders.isEmpty) {
            return const EmptyState(
              icon: Icons.notifications_none_rounded,
              title: 'No pending reminders',
              subtitle: 'You\'re all caught up! Reminders for expiring documents and payments will appear here.',
            );
          }

          final overdue = reminders.where((r) => r.isOverdue).toList();
          final today = reminders.where((r) => r.isDueToday && !r.isOverdue).toList();
          final upcoming = reminders.where((r) => !r.isOverdue && !r.isDueToday).toList();

          return RefreshIndicator(
            onRefresh: () => ref.read(remindersNotifierProvider.notifier).refresh(),
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                if (overdue.isNotEmpty) ...[
                  _GroupHeader('Overdue', AppColors.error),
                  ...overdue.map((r) => _ReminderCard(reminder: r)),
                ],
                if (today.isNotEmpty) ...[
                  _GroupHeader('Today', AppColors.warning),
                  ...today.map((r) => _ReminderCard(reminder: r)),
                ],
                if (upcoming.isNotEmpty) ...[
                  _GroupHeader('Upcoming', AppColors.textSecondary),
                  ...upcoming.map((r) => _ReminderCard(reminder: r)),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  void _showAddReminderSheet(BuildContext context, WidgetRef ref) {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    DateTime dueDate = DateTime.now().add(const Duration(days: 1));
    String type = 'custom';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Padding(
          padding: EdgeInsets.only(
            left: 20, right: 20, top: 24,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('New Reminder', style: AppTextStyles.h3),
              const SizedBox(height: 16),
              AppTextField(controller: titleCtrl, label: 'Title', hint: 'e.g. Insurance renewal'),
              const SizedBox(height: 12),
              AppTextField(controller: descCtrl, label: 'Description (optional)', hint: 'Additional notes'),
              const SizedBox(height: 12),
              AppTextField(
                controller: TextEditingController(text: AppFormatters.date(dueDate)),
                label: 'Due Date',
                readOnly: true,
                prefixIcon: Icons.calendar_today_outlined,
                onTap: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: dueDate,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
                  );
                  if (picked != null) setState(() => dueDate = picked);
                },
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () {
                    if (titleCtrl.text.isEmpty) return;
                    ref.read(remindersNotifierProvider.notifier).create({
                      'title': titleCtrl.text.trim(),
                      'description': descCtrl.text.trim(),
                      'dueDate': dueDate.toIso8601String(),
                      'type': type,
                    });
                    Navigator.pop(ctx);
                  },
                  child: const Text('Save Reminder'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  final String title;
  final Color color;
  const _GroupHeader(this.title, this.color);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
    child: Row(children: [
      Container(width: 3, height: 14, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
      const SizedBox(width: 8),
      Text(title, style: AppTextStyles.label.copyWith(color: color, fontWeight: FontWeight.w600)),
    ]),
  );
}

class _ReminderCard extends ConsumerWidget {
  final ReminderModel reminder;
  const _ReminderCard({required this.reminder});

  IconData get _typeIcon {
    switch (reminder.type) {
      case 'document_expiry': return Icons.description_outlined;
      case 'payment': return Icons.payment_outlined;
      case 'service': return Icons.build_outlined;
      default: return Icons.notifications_outlined;
    }
  }

  Color get _typeColor {
    if (reminder.isOverdue) return AppColors.error;
    if (reminder.isDueToday) return AppColors.warning;
    return AppColors.primary;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Dismissible(
      key: Key(reminder.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: AppColors.secondary,
        child: const Icon(Icons.check_circle_outline, color: Colors.white),
      ),
      onDismissed: (_) => ref.read(remindersNotifierProvider.notifier).complete(reminder.id),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: reminder.isOverdue
                ? AppColors.error.withOpacity(0.3)
                : AppColors.border,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: _typeColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(_typeIcon, color: _typeColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(reminder.title, style: AppTextStyles.body1.copyWith(fontWeight: FontWeight.w600)),
                if (reminder.description != null && reminder.description!.isNotEmpty)
                  Text(reminder.description!, style: AppTextStyles.caption),
                const SizedBox(height: 4),
                Text(
                  AppFormatters.relativeDate(reminder.dueDate),
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _typeColor,
                  ),
                ),
              ]),
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, size: 18, color: AppColors.textHint),
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'complete', child: Text('Mark Complete')),
                const PopupMenuItem(value: 'dismiss', child: Text('Dismiss')),
              ],
              onSelected: (val) {
                if (val == 'complete') ref.read(remindersNotifierProvider.notifier).complete(reminder.id);
                if (val == 'dismiss') ref.read(remindersNotifierProvider.notifier).dismiss(reminder.id);
              },
            ),
          ],
        ),
      ),
    );
  }
}

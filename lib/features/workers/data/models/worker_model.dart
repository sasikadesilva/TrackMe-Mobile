import 'package:hive/hive.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/network/connectivity_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_text_field.dart';

part 'worker_model.g.dart';

// ── Model ─────────────────────────────────────────────────────────────────────
@HiveType(typeId: AppConstants.workerTypeId)
class WorkerModel extends HiveObject {
  @HiveField(0) String id;
  @HiveField(1) String name;
  @HiveField(2) String? phone;
  @HiveField(3) double dailyRate;
  @HiveField(4) String role;
  @HiveField(5) bool isActive;
  @HiveField(6) double totalEarned;
  @HiveField(7) double totalPaid;
  @HiveField(8) double outstandingBalance;
  @HiveField(9) String? assignedPlot;

  WorkerModel({
    required this.id,
    required this.name,
    this.phone,
    required this.dailyRate,
    required this.role,
    required this.isActive,
    required this.totalEarned,
    required this.totalPaid,
    required this.outstandingBalance,
    this.assignedPlot,
  });

  factory WorkerModel.fromJson(Map<String, dynamic> json) => WorkerModel(
    id: json['_id'] ?? json['id'] ?? '',
    name: json['name'] ?? '',
    phone: json['phone'],
    dailyRate: (json['dailyRate'] ?? 0).toDouble(),
    role: json['role'] ?? 'laborer',
    isActive: json['isActive'] ?? true,
    totalEarned: (json['totalEarned'] ?? 0).toDouble(),
    totalPaid: (json['totalPaid'] ?? 0).toDouble(),
    outstandingBalance: (json['outstandingBalance'] ?? 0).toDouble(),
    assignedPlot: json['assignedPlot'],
  );
}

// ── Repository ────────────────────────────────────────────────────────────────
class WorkerRepository {
  final Dio _dio;
  final Box<WorkerModel> _box;
  final bool _isOnline;
  WorkerRepository(this._dio, this._box, this._isOnline);

  Future<List<WorkerModel>> getWorkers() async {
    if (_isOnline) {
      try {
        final res = await _dio.get('/workers');
        final workers = (res.data['data'] as List).map((w) => WorkerModel.fromJson(w)).toList();
        for (final w in workers) await _box.put(w.id, w);
        return workers;
      } catch (_) {}
    }
    return _box.values.toList();
  }

  Future<WorkerModel?> getWorker(String id) async {
    if (_isOnline) {
      try {
        final res = await _dio.get('/workers/$id/summary');
        final w = WorkerModel.fromJson(res.data['data']['worker']);
        await _box.put(w.id, w);
        return w;
      } catch (_) {}
    }
    return _box.get(id);
  }

  Future<WorkerModel> createWorker(Map<String, dynamic> data) async {
    final res = await _dio.post('/workers', data: data);
    final w = WorkerModel.fromJson(res.data['data']);
    await _box.put(w.id, w);
    return w;
  }

  Future<void> markAttendance(String id, DateTime date, bool present) async {
    await _dio.post('/workers/$id/attendance', data: {'date': date.toIso8601String(), 'present': present});
  }

  Future<void> addPayment(String id, double amount) async {
    await _dio.post('/workers/$id/payments', data: {'amount': amount, 'date': DateTime.now().toIso8601String(), 'method': 'cash'});
  }
}

final workerRepositoryProvider = Provider<WorkerRepository>((ref) => WorkerRepository(
  ref.watch(dioProvider), Hive.box<WorkerModel>(AppConstants.workerBox), ref.watch(isOnlineProvider),
));

class WorkersNotifier extends AsyncNotifier<List<WorkerModel>> {
  @override
  Future<List<WorkerModel>> build() async => ref.watch(workerRepositoryProvider).getWorkers();
  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => ref.read(workerRepositoryProvider).getWorkers());
  }
  Future<void> create(Map<String, dynamic> data) async {
    await ref.read(workerRepositoryProvider).createWorker(data);
    await refresh();
  }
}

final workersNotifierProvider = AsyncNotifierProvider<WorkersNotifier, List<WorkerModel>>(WorkersNotifier.new);
final workerDetailProvider = FutureProvider.family<WorkerModel?, String>((ref, id) => ref.watch(workerRepositoryProvider).getWorker(id));

// ── Workers List Page ──────────────────────────────────────────────────────────
class WorkersListPage extends ConsumerWidget {
  const WorkersListPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workersAsync = ref.watch(workersNotifierProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Workers'), actions: [IconButton(icon: const Icon(Icons.add_rounded), onPressed: () => context.push('/workers/add'))]),
      body: workersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (workers) {
          if (workers.isEmpty) return EmptyState(icon: Icons.people_outline, title: 'No workers yet', subtitle: 'Add workers to track attendance and payments', buttonLabel: 'Add Worker', onButton: () => context.push('/workers/add'));
          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: workers.length,
            itemBuilder: (_, i) {
              final w = workers[i];
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(color: AppColors.cardBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => context.push('/workers/${w.id}'),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(children: [
                      CircleAvatar(backgroundColor: AppColors.workerLight, child: Text(w.name[0].toUpperCase(), style: const TextStyle(color: AppColors.workerColor, fontWeight: FontWeight.w700, fontFamily: 'Poppins'))),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(w.name, style: AppTextStyles.h4),
                        Text('${w.role} • LKR ${w.dailyRate}/day', style: AppTextStyles.caption),
                      ])),
                      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        if (w.outstandingBalance > 0)
                          Text(AppFormatters.currency(w.outstandingBalance), style: AppTextStyles.body2.copyWith(color: AppColors.error, fontWeight: FontWeight.w600)),
                        Text('due', style: AppTextStyles.caption),
                      ]),
                    ]),
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/workers/add'),
        backgroundColor: AppColors.workerColor,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Add Worker', style: TextStyle(color: Colors.white, fontFamily: 'Poppins', fontWeight: FontWeight.w600)),
      ),
    );
  }
}

// ── Add Worker Page ───────────────────────────────────────────────────────────
class AddWorkerPage extends ConsumerStatefulWidget {
  const AddWorkerPage({super.key});
  @override
  ConsumerState<AddWorkerPage> createState() => _AddWorkerPageState();
}

class _AddWorkerPageState extends ConsumerState<AddWorkerPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _rateCtrl = TextEditingController();
  final _plotCtrl = TextEditingController();
  String _role = 'laborer';
  bool _loading = false;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ref.read(workersNotifierProvider.notifier).create({
        'name': _nameCtrl.text.trim(), 'phone': _phoneCtrl.text.trim(),
        'dailyRate': double.parse(_rateCtrl.text), 'role': _role,
        'assignedPlot': _plotCtrl.text.trim(),
      });
      if (mounted) context.go('/workers');
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: AppColors.error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Worker')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(children: [
            AppTextField(controller: _nameCtrl, label: 'Name', hint: 'Nimal Perera', prefixIcon: Icons.person_outline, validator: (v) => v!.isEmpty ? 'Required' : null),
            const SizedBox(height: 14),
            AppTextField(controller: _phoneCtrl, label: 'Phone', hint: '077 xxx xxxx', keyboardType: TextInputType.phone),
            const SizedBox(height: 14),
            AppTextField(controller: _rateCtrl, label: 'Daily Rate (LKR)', hint: '1500', keyboardType: TextInputType.number, validator: (v) => v!.isEmpty ? 'Required' : null),
            const SizedBox(height: 14),
            _DropdownField(label: 'Role', value: _role, items: const {'laborer': 'Laborer', 'supervisor': 'Supervisor', 'driver': 'Driver', 'other': 'Other'}, onChanged: (v) => setState(() => _role = v!)),
            const SizedBox(height: 14),
            AppTextField(controller: _plotCtrl, label: 'Assigned Plot', hint: 'North section'),
            const SizedBox(height: 28),
            LoadingButton(label: 'Add Worker', isLoading: _loading, onPressed: _submit),
          ]),
        ),
      ),
    );
  }
}

// ── Worker Detail Page ────────────────────────────────────────────────────────
class WorkerDetailPage extends ConsumerWidget {
  final String workerId;
  const WorkerDetailPage({super.key, required this.workerId});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workerAsync = ref.watch(workerDetailProvider(workerId));
    return workerAsync.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('Error: $e'))),
      data: (worker) {
        if (worker == null) return const Scaffold(body: Center(child: Text('Worker not found')));
        return Scaffold(
          appBar: AppBar(title: Text(worker.name)),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              CircleAvatar(radius: 36, backgroundColor: AppColors.workerLight, child: Text(worker.name[0].toUpperCase(), style: const TextStyle(fontSize: 28, color: AppColors.workerColor, fontWeight: FontWeight.w700, fontFamily: 'Poppins'))),
              const SizedBox(height: 12),
              Text(worker.name, style: AppTextStyles.h2),
              Text('${worker.role} • LKR ${worker.dailyRate}/day', style: AppTextStyles.body2),
              const SizedBox(height: 24),
              Row(children: [
                Expanded(child: StatCard(title: 'Total Earned', value: AppFormatters.compactCurrency(worker.totalEarned), icon: Icons.work_outline, color: AppColors.workerColor, bgColor: AppColors.workerLight)),
                const SizedBox(width: 12),
                Expanded(child: StatCard(title: 'Outstanding', value: AppFormatters.compactCurrency(worker.outstandingBalance), icon: Icons.account_balance_wallet_outlined, color: worker.outstandingBalance > 0 ? AppColors.error : AppColors.secondary, bgColor: worker.outstandingBalance > 0 ? AppColors.errorLight : AppColors.secondaryLight)),
              ]),
              const SizedBox(height: 20),
              if (worker.outstandingBalance > 0)
                LoadingButton(
                  label: 'Record Payment',
                  isLoading: false,
                  color: AppColors.workerColor,
                  icon: const Icon(Icons.payment_outlined, color: Colors.white),
                  onPressed: () async {
                    final ctrl = TextEditingController(text: worker.outstandingBalance.toStringAsFixed(0));
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: const Text('Record Payment'),
                        content: AppTextField(controller: ctrl, label: 'Amount (LKR)', keyboardType: TextInputType.number),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
                        ],
                      ),
                    );
                    if (confirmed == true && context.mounted) {
                      await ref.read(workerRepositoryProvider).addPayment(workerId, double.parse(ctrl.text));
                      ref.invalidate(workerDetailProvider(workerId));
                    }
                  },
                ),
            ]),
          ),
        );
      },
    );
  }
}

// Helper
class _DropdownField extends StatelessWidget {
  final String label, value;
  final Map<String, String> items;
  final void Function(String?) onChanged;
  const _DropdownField({required this.label, required this.value, required this.items, required this.onChanged});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label, style: AppTextStyles.label), const SizedBox(height: 6),
    DropdownButtonFormField<String>(value: value, onChanged: onChanged, decoration: const InputDecoration(),
      items: items.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList()),
  ]);
}

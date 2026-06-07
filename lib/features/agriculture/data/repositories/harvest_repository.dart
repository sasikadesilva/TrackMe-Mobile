import 'package:dio/dio.dart';
import 'package:hive/hive.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/network/connectivity_service.dart';
import '../../../../core/services/qr_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/attachment_picker.dart';
import '../../../../shared/widgets/qr_share_sheet.dart';
import '../../../../core/services/upload_service.dart';
import '../models/harvest_model.dart';

// ── Repository ────────────────────────────────────────────────────────────────
class HarvestRepository {
  final Dio _dio;
  final Box<HarvestModel> _box;
  final bool _isOnline;

  HarvestRepository(this._dio, this._box, this._isOnline);

  Future<List<HarvestModel>> getHarvests({String? cropType}) async {
    if (_isOnline) {
      try {
        final res = await _dio.get('/harvests', queryParameters: {
          if (cropType != null) 'cropType': cropType,
          'limit': 50,
        });
        final harvests = (res.data['data'] as List).map((h) => HarvestModel.fromJson(h)).toList();
        for (final h in harvests) await _box.put(h.id, h);
        return harvests;
      } catch (_) {}
    }
    return _box.values.toList()..sort((a, b) => b.harvestDate.compareTo(a.harvestDate));
  }

  Future<HarvestModel> createHarvest(Map<String, dynamic> data) async {
    final res = await _dio.post('/harvests', data: data);
    final h = HarvestModel.fromJson(res.data['data']);
    await _box.put(h.id, h);
    return h;
  }

  Future<void> deleteHarvest(String id) async {
    await _dio.delete('/harvests/$id');
    await _box.delete(id);
  }

  Future<Map<String, dynamic>> getMonthlyStats({int? year}) async {
    final res = await _dio.get('/harvests/stats/monthly', queryParameters: {'year': year ?? DateTime.now().year});
    return {'data': res.data['data']};
  }
}

final harvestRepositoryProvider = Provider<HarvestRepository>((ref) => HarvestRepository(
  ref.watch(dioProvider),
  Hive.box<HarvestModel>(AppConstants.harvestBox),
  ref.watch(isOnlineProvider),
));

class HarvestsNotifier extends AsyncNotifier<List<HarvestModel>> {
  @override
  Future<List<HarvestModel>> build() async => ref.watch(harvestRepositoryProvider).getHarvests();

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => ref.read(harvestRepositoryProvider).getHarvests());
  }

  Future<HarvestModel> create(Map<String, dynamic> data) async {
    final harvest = await ref.read(harvestRepositoryProvider).createHarvest(data);
    await refresh();
    return harvest;
  }

  Future<void> uploadAttachments(String harvestId, List<LocalAttachment> files) async {
    final svc = UploadService(ref.read(dioProvider));
    await svc.uploadAttachments(endpoint: '/harvests/$harvestId/attachments', files: files);
  }
}

final harvestsNotifierProvider = AsyncNotifierProvider<HarvestsNotifier, List<HarvestModel>>(HarvestsNotifier.new);

// ── Agriculture Dashboard ─────────────────────────────────────────────────────
class AgricultureDashboardPage extends ConsumerWidget {
  const AgricultureDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final harvestsAsync = ref.watch(harvestsNotifierProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Agriculture')),
      body: harvestsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (harvests) {
          final totalIncome = harvests.fold(0.0, (s, h) => s + h.income);
          final totalProfit = harvests.fold(0.0, (s, h) => s + h.profit);

          return RefreshIndicator(
            onRefresh: () => ref.read(harvestsNotifierProvider.notifier).refresh(),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(children: [
                    Expanded(child: StatCard(title: 'Total Income', value: AppFormatters.compactCurrency(totalIncome), icon: Icons.trending_up_rounded, color: AppColors.agriColor, bgColor: AppColors.agriLight)),
                    const SizedBox(width: 12),
                    Expanded(child: StatCard(title: 'Total Profit', value: AppFormatters.compactCurrency(totalProfit), icon: Icons.savings_outlined, color: AppColors.secondary, bgColor: AppColors.secondaryLight)),
                  ]),
                  const SizedBox(height: 16),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text('Harvest Records', style: AppTextStyles.h4),
                    TextButton.icon(onPressed: () => context.push('/workers'), icon: const Icon(Icons.people_outline, size: 16), label: const Text('Workers')),
                  ]),
                  const SizedBox(height: 8),
                  if (harvests.isEmpty)
                    EmptyState(
                      icon: Icons.eco_outlined,
                      title: 'No harvest records',
                      subtitle: 'Track coconut, cinnamon, and other crop harvests',
                      buttonLabel: 'Add Harvest',
                      onButton: () => context.push('/agriculture/harvest/add'),
                    )
                  else
                    ...harvests.map((h) => _HarvestCard(harvest: h)),
                ],
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/agriculture/harvest/add'),
        backgroundColor: AppColors.agriColor,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Add Harvest', style: TextStyle(color: Colors.white, fontFamily: 'Poppins', fontWeight: FontWeight.w600)),
      ),
    );
  }
}

class _HarvestCard extends ConsumerWidget {
  final HarvestModel harvest;
  const _HarvestCard({required this.harvest});

  Color get _cropColor {
    switch (harvest.cropType) {
      case 'coconut': return const Color(0xFF7C3AED);
      case 'cinnamon': return const Color(0xFFD97706);
      case 'tea': return AppColors.agriColor;
      default: return AppColors.secondary;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.cardBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
      child: Row(
        children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(color: _cropColor.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
            child: Icon(Icons.eco_rounded, color: _cropColor, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${harvest.cropType[0].toUpperCase()}${harvest.cropType.substring(1)}${harvest.plotName != null ? ' – ${harvest.plotName}' : ''}', style: AppTextStyles.h4),
              Text('${harvest.quantity} ${harvest.unit} @ LKR ${harvest.pricePerUnit}/${harvest.unit}', style: AppTextStyles.caption),
              Text(AppFormatters.date(harvest.harvestDate), style: AppTextStyles.caption),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(AppFormatters.currency(harvest.income), style: AppTextStyles.h4.copyWith(color: AppColors.agriColor)),
            Text('profit: ${AppFormatters.currency(harvest.profit)}',
              style: AppTextStyles.caption.copyWith(color: harvest.profit >= 0 ? AppColors.secondary : AppColors.error)),
          ]),
          const SizedBox(width: 4),
          IconButton(
            icon: const Icon(Icons.qr_code_rounded, size: 20),
            color: AppColors.agriColor,
            tooltip: 'Share via QR',
            onPressed: () async {
              try {
                final svc = QRService(ref.read(dioProvider));
                final result = await svc.generateHarvestQR(harvest.id);
                if (context.mounted) {
                  await showQrShareSheet(
                    context,
                    token: result.token,
                    type: result.type,
                    expiresAt: result.expiresAt,
                    title: '${harvest.cropType[0].toUpperCase()}${harvest.cropType.substring(1)} Harvest',
                    subtitle: harvest.plotName ?? AppFormatters.date(harvest.harvestDate),
                  );
                }
              } catch (e) {
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e'), backgroundColor: AppColors.error));
              }
            },
          ),
        ],
      ),
    );
  }
}

// ── Add Harvest Page ──────────────────────────────────────────────────────────
class AddHarvestPage extends ConsumerStatefulWidget {
  const AddHarvestPage({super.key});
  @override
  ConsumerState<AddHarvestPage> createState() => _AddHarvestPageState();
}

class _AddHarvestPageState extends ConsumerState<AddHarvestPage> {
  final _formKey = GlobalKey<FormState>();
  final _quantityCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _plotCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _expLabelCtrl = TextEditingController();
  final _expAmountCtrl = TextEditingController();
  String _cropType = 'coconut';
  String _unit = 'nuts';
  DateTime _date = DateTime.now();
  final List<Map<String, dynamic>> _expenses = [];
  final List<LocalAttachment> _attachments = [];
  bool _loading = false;

  double get _income => (double.tryParse(_quantityCtrl.text) ?? 0) * (double.tryParse(_priceCtrl.text) ?? 0);

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final harvest = await ref.read(harvestsNotifierProvider.notifier).create({
        'cropType': _cropType,
        'harvestDate': _date.toIso8601String(),
        'quantity': double.parse(_quantityCtrl.text),
        'unit': _unit,
        'pricePerUnit': double.parse(_priceCtrl.text),
        'plotName': _plotCtrl.text.trim(),
        'notes': _notesCtrl.text.trim(),
        'expenses': _expenses,
      });
      if (_attachments.isNotEmpty) {
        await ref.read(harvestsNotifierProvider.notifier).uploadAttachments(harvest.id, _attachments);
      }
      if (mounted) context.go('/agriculture');
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: AppColors.error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  static const _cropUnits = {
    'coconut': 'nuts', 'cinnamon': 'kg', 'rice': 'kg', 'vegetables': 'kg',
    'fruits': 'kg', 'tea': 'kg', 'rubber': 'kg', 'other': 'kg',
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Record Harvest')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(children: [
            _DropdownField(label: 'Crop Type', value: _cropType, items: const {'coconut': 'Coconut', 'cinnamon': 'Cinnamon', 'rice': 'Rice', 'vegetables': 'Vegetables', 'fruits': 'Fruits', 'tea': 'Tea', 'rubber': 'Rubber', 'other': 'Other'},
              onChanged: (v) => setState(() {
                _cropType = v!;
                _unit = _cropUnits[v] ?? 'kg';
              })),
            const SizedBox(height: 14),
            _DatePickerField(label: 'Harvest Date', value: _date, onPick: (d) => setState(() => _date = d)),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(child: AppTextField(controller: _quantityCtrl, label: 'Quantity', hint: '500', keyboardType: TextInputType.number, onChanged: (_) => setState(() {}), validator: (v) => v!.isEmpty ? 'Required' : null)),
              const SizedBox(width: 12),
              Expanded(child: AppTextField(controller: _priceCtrl, label: 'Price per $_unit (LKR)', hint: '25', keyboardType: TextInputType.number, onChanged: (_) => setState(() {}), validator: (v) => v!.isEmpty ? 'Required' : null)),
            ]),
            if (_income > 0) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.agriLight, borderRadius: BorderRadius.circular(10)),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('Expected Income', style: AppTextStyles.label.copyWith(color: AppColors.agriColor)),
                  Text(AppFormatters.currency(_income), style: AppTextStyles.h4.copyWith(color: AppColors.agriColor)),
                ]),
              ),
            ],
            const SizedBox(height: 14),
            AppTextField(controller: _plotCtrl, label: 'Plot / Location', hint: 'North plot'),
            const SizedBox(height: 16),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('Expenses', style: AppTextStyles.h4),
              TextButton.icon(
                onPressed: () {
                  if (_expLabelCtrl.text.isNotEmpty && _expAmountCtrl.text.isNotEmpty) {
                    setState(() {
                      _expenses.add({'label': _expLabelCtrl.text, 'amount': double.parse(_expAmountCtrl.text)});
                      _expLabelCtrl.clear(); _expAmountCtrl.clear();
                    });
                  }
                },
                icon: const Icon(Icons.add, size: 16), label: const Text('Add'),
              ),
            ]),
            Row(children: [
              Expanded(child: AppTextField(controller: _expLabelCtrl, label: 'Expense', hint: 'Labor cost')),
              const SizedBox(width: 12),
              Expanded(child: AppTextField(controller: _expAmountCtrl, label: 'Amount (LKR)', hint: '2000', keyboardType: TextInputType.number)),
            ]),
            ..._expenses.map((e) => Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(children: [
                Expanded(child: Text(e['label'], style: AppTextStyles.body2)),
                Text(AppFormatters.currency(e['amount']), style: AppTextStyles.body2),
                IconButton(icon: const Icon(Icons.close, size: 16), onPressed: () => setState(() => _expenses.remove(e))),
              ]),
            )),
            const SizedBox(height: 14),
            AppTextField(controller: _notesCtrl, label: 'Notes', maxLines: 2),
            const SizedBox(height: 16),
            AttachmentPicker(
              onLocalAdded: (files) => setState(() {
                _attachments.clear();
                _attachments.addAll(files);
              }),
              onUploadedDeleted: (_) {},
            ),
            const SizedBox(height: 28),
            LoadingButton(label: 'Save Harvest', isLoading: _loading, onPressed: _submit),
          ]),
        ),
      ),
    );
  }
}

// Reusable helpers (re-exported from vehicles pages)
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

class _DatePickerField extends StatelessWidget {
  final String label;
  final DateTime value;
  final void Function(DateTime) onPick;
  const _DatePickerField({required this.label, required this.value, required this.onPick});
  @override
  Widget build(BuildContext context) {
    final ctrl = TextEditingController(text: '${value.day}/${value.month}/${value.year}');
    return AppTextField(controller: ctrl, label: label, readOnly: true, prefixIcon: Icons.calendar_today_outlined,
      onTap: () async {
        final picked = await showDatePicker(context: context, initialDate: value, firstDate: DateTime(2000), lastDate: DateTime.now());
        if (picked != null) onPick(picked);
      });
  }
}

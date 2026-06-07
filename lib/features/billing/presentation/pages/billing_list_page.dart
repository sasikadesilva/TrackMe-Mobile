import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hive/hive.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/services/qr_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/attachment_picker.dart';
import '../../../../shared/widgets/qr_share_sheet.dart';
import '../../../inventory/data/models/inventory_model.dart';
import '../../../inventory/data/repositories/inventory_repository.dart';
import '../../data/models/bill_model.dart';
import '../../data/repositories/billing_repository.dart';
import 'bill_scan_page.dart';

// ── Billing List (tabbed) ─────────────────────────────────────────────────────
class BillingListPage extends ConsumerStatefulWidget {
  const BillingListPage({super.key});
  @override
  ConsumerState<BillingListPage> createState() => _BillingListPageState();
}

class _BillingListPageState extends ConsumerState<BillingListPage> with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _tabs.addListener(() => setState(() {})); // rebuild FAB on tab switch
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final myBillsAsync  = ref.watch(billsNotifierProvider);
    final recvAsync     = ref.watch(receivedBillsNotifierProvider);
    final isMyTab       = _tabs.index == 0;

    // Received count badge
    final recvCount = recvAsync.valueOrNull?.length ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Billing'),
        actions: [
          if (isMyTab)
            IconButton(icon: const Icon(Icons.add_rounded), tooltip: 'New Bill', onPressed: () => context.push('/billing/create')),
          if (!isMyTab)
            IconButton(
              icon: const Icon(Icons.qr_code_scanner_rounded),
              tooltip: 'Scan Bill QR to Import',
              onPressed: () => _scanImport(context),
            ),
        ],
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            const Tab(text: 'My Bills'),
            Tab(
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Text('Received'),
                if (recvCount > 0) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(color: AppColors.billingColor, borderRadius: BorderRadius.circular(10)),
                    child: Text('$recvCount', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                  ),
                ],
              ]),
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          // ── My Bills tab ───────────────────────────────────────────────────
          myBillsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Error: $e')),
            data: (bills) => bills.isEmpty
                ? EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'No bills yet',
                    subtitle: 'Create invoices and track your sales',
                    buttonLabel: 'Create Bill',
                    onButton: () => context.push('/billing/create'),
                  )
                : RefreshIndicator(
                    onRefresh: () => ref.read(billsNotifierProvider.notifier).refresh(),
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: bills.length,
                      itemBuilder: (_, i) => _BillCard(bill: bills[i]),
                    ),
                  ),
          ),
          // ── Received tab ───────────────────────────────────────────────────
          recvAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Error: $e')),
            data: (bills) => bills.isEmpty
                ? EmptyState(
                    icon: Icons.inbox_outlined,
                    title: 'No received bills',
                    subtitle: 'Scan a QR code from another TrackMe user to import their bill',
                    buttonLabel: 'Scan QR',
                    onButton: () => _scanImport(context),
                  )
                : RefreshIndicator(
                    onRefresh: () => ref.read(receivedBillsNotifierProvider.notifier).refresh(),
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: bills.length,
                      itemBuilder: (_, i) => _BillCard(bill: bills[i], received: true),
                    ),
                  ),
          ),
        ],
      ),
      floatingActionButton: isMyTab
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/billing/create'),
              backgroundColor: AppColors.billingColor,
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text('New Bill', style: TextStyle(color: Colors.white, fontFamily: 'Poppins', fontWeight: FontWeight.w600)),
            )
          : FloatingActionButton.extended(
              onPressed: () => _scanImport(context),
              backgroundColor: AppColors.secondary,
              icon: const Icon(Icons.qr_code_scanner_rounded, color: Colors.white),
              label: const Text('Scan & Import', style: TextStyle(color: Colors.white, fontFamily: 'Poppins', fontWeight: FontWeight.w600)),
            ),
    );
  }

  Future<void> _scanImport(BuildContext context) async {
    final token = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const _BillImportScanPage()),
    );
    if (token == null || !mounted) return;
    try {
      await ref.read(receivedBillsNotifierProvider.notifier).importFromQR(token);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Bill imported successfully'), backgroundColor: AppColors.secondary),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Import failed: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }
}

class _BillCard extends ConsumerWidget {
  final BillModel bill;
  final bool received;
  const _BillCard({required this.bill, this.received = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: received ? AppColors.secondary.withOpacity(0.3) : AppColors.border,
          width: received ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push('/billing/${bill.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (received && bill.sharedByName != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(children: [
                    const Icon(Icons.inbox_rounded, size: 13, color: AppColors.secondary),
                    const SizedBox(width: 4),
                    Text('From ${bill.sharedByName}', style: const TextStyle(fontFamily: 'Poppins', fontSize: 11, color: AppColors.secondary, fontWeight: FontWeight.w600)),
                    const Spacer(),
                    if (!bill.includedInAnalytics)
                      const StatusBadge(label: 'EXCLUDED', color: AppColors.textHint, bgColor: Color(0xFFECECEC)),
                  ]),
                ),
              Row(
                children: [
                  Container(
                    width: 44, height: 44,
                    decoration: BoxDecoration(
                      color: received ? AppColors.secondary.withOpacity(0.1) : AppColors.billingLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      received ? Icons.move_to_inbox_rounded : Icons.receipt_long_rounded,
                      color: received ? AppColors.secondary : AppColors.billingColor,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Text(bill.billNumber, style: AppTextStyles.h4),
                          const SizedBox(width: 8),
                          StatusBadge(
                            label: bill.status.toUpperCase(),
                            color: bill.statusColor,
                            bgColor: bill.statusColor.withOpacity(0.1),
                          ),
                        ]),
                        const SizedBox(height: 4),
                        Text(bill.customerName, style: AppTextStyles.body2),
                        Text(AppFormatters.date(bill.billDate), style: AppTextStyles.caption),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(AppFormatters.currency(bill.total), style: AppTextStyles.h4.copyWith(color: received ? AppColors.secondary : AppColors.billingColor)),
                      Text('${bill.items.length} items', style: AppTextStyles.caption),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Create Bill ───────────────────────────────────────────────────────────────
class CreateBillPage extends ConsumerStatefulWidget {
  const CreateBillPage({super.key});
  @override
  ConsumerState<CreateBillPage> createState() => _CreateBillPageState();
}

class _CreateBillPageState extends ConsumerState<CreateBillPage> {
  final _formKey = GlobalKey<FormState>();
  final _customerCtrl = TextEditingController();
  final _customerPhoneCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final List<Map<String, dynamic>> _items = [];
  double _discount = 0;
  double _taxRate = 0;
  bool _loading = false;
  List<LocalAttachment> _attachments = [];
  late bool _useInventory;

  @override
  void initState() {
    super.initState();
    _useInventory = Hive.box(AppConstants.settingsBox).get('useInventoryByDefault', defaultValue: false) as bool;
  }

  double get _subtotal => _items.fold(0, (sum, i) => sum + (i['qty'] as double) * (i['price'] as double));
  double get _discountAmt => _discount;
  double get _taxAmt => (_subtotal - _discountAmt) * _taxRate / 100;
  double get _total => _subtotal - _discountAmt + _taxAmt;

  Future<void> _openScanPage() async {
    final result = await Navigator.push<ScannedBillData>(
      context,
      MaterialPageRoute(builder: (_) => const BillScanPage()),
    );
    if (result == null) return;
    setState(() {
      if (result.customerName != null && _customerCtrl.text.isEmpty) _customerCtrl.text = result.customerName!;
      if (result.customerPhone != null && _customerPhoneCtrl.text.isEmpty) _customerPhoneCtrl.text = result.customerPhone!;
      for (final item in result.items) _items.add(item);
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Filled ${result.items.length} item(s) from scan'), backgroundColor: AppColors.secondary),
      );
    }
  }

  void _addItem() {
    if (_useInventory) {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        builder: (_) => _InventoryPickerSheet(onAdd: (item) {
          setState(() => _items.add(item));
        }),
      );
    } else {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (_) => _AddItemSheet(onAdd: (item) {
          setState(() => _items.add(item));
        }),
      );
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Add at least one item')));
      return;
    }
    setState(() => _loading = true);
    try {
      final bill = await ref.read(billsNotifierProvider.notifier).create({
        'customerName': _customerCtrl.text.trim(),
        'customerPhone': _customerPhoneCtrl.text.trim(),
        'items': _items.map((i) => {
          'name': i['name'],
          'quantity': i['qty'],
          'unitPrice': i['price'],
          'unit': i['unit'] ?? 'pcs',
          if (i['inventoryId'] != null) 'inventoryId': i['inventoryId'],
        }).toList(),
        'discountType': 'fixed',
        'discountValue': _discount,
        'taxRate': _taxRate,
        'notes': _notesCtrl.text.trim(),
      });
      // Upload attachments if any
      if (_attachments.isNotEmpty && bill != null) {
        try {
          await ref.read(billsNotifierProvider.notifier).uploadAttachments(bill.id, _attachments);
        } catch (_) {} // Non-blocking — bill already created
      }
      if (mounted) context.go('/billing');
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: AppColors.error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Bill'),
        actions: [
          TextButton.icon(
            onPressed: _openScanPage,
            icon: const Icon(Icons.document_scanner_outlined, size: 18),
            label: const Text('Scan Bill', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600)),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Scan banner
              GestureDetector(
                onTap: _openScanPage,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.primary.withOpacity(0.2)),
                  ),
                  child: Row(children: [
                    const Icon(Icons.document_scanner_outlined, color: AppColors.primary, size: 20),
                    const SizedBox(width: 10),
                    const Expanded(child: Text('Scan a physical bill to auto-fill customer & items', style: TextStyle(fontFamily: 'Poppins', fontSize: 12.5, color: AppColors.primary))),
                    const Icon(Icons.arrow_forward_ios_rounded, size: 13, color: AppColors.primary),
                  ]),
                ),
              ),
              const SizedBox(height: 20),
              Text('Customer Info', style: AppTextStyles.h4),
              const SizedBox(height: 12),
              AppTextField(controller: _customerCtrl, label: 'Customer Name', hint: 'John Silva', prefixIcon: Icons.person_outline, validator: (v) => v!.isEmpty ? 'Required' : null),
              const SizedBox(height: 12),
              AppTextField(controller: _customerPhoneCtrl, label: 'Phone (optional)', hint: '077 xxx xxxx', keyboardType: TextInputType.phone),
              const SizedBox(height: 20),
              // Inventory toggle
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: _useInventory ? AppColors.primaryLight : AppColors.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _useInventory ? AppColors.primary.withOpacity(0.3) : AppColors.border),
                ),
                child: Row(children: [
                  Icon(Icons.inventory_2_outlined, size: 18, color: _useInventory ? AppColors.primary : AppColors.textHint),
                  const SizedBox(width: 8),
                  const Expanded(child: Text('Use Inventory', style: TextStyle(fontFamily: 'Poppins', fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary))),
                  Switch(
                    value: _useInventory,
                    onChanged: (v) => setState(() => _useInventory = v),
                    activeColor: AppColors.primary,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ]),
              ),
              const SizedBox(height: 12),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('Items', style: AppTextStyles.h4),
                TextButton.icon(
                  onPressed: _addItem,
                  icon: Icon(_useInventory ? Icons.inventory_2_outlined : Icons.add, size: 18),
                  label: Text(_useInventory ? 'From Inventory' : 'Add Item'),
                ),
              ]),
              if (_items.isEmpty)
                Container(
                  width: double.infinity, padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(border: Border.all(color: AppColors.border, style: BorderStyle.solid), borderRadius: BorderRadius.circular(12)),
                  child: const Text('No items added yet', textAlign: TextAlign.center, style: TextStyle(color: AppColors.textHint, fontFamily: 'Poppins')),
                )
              else
                ...List.generate(_items.length, (i) {
                  final item = _items[i];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.border)),
                    child: Row(
                      children: [
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(item['name'], style: AppTextStyles.body1.copyWith(fontWeight: FontWeight.w600)),
                          Text('${item['qty']} × LKR ${item['price']}', style: AppTextStyles.caption),
                        ])),
                        Text(AppFormatters.currency((item['qty'] as double) * (item['price'] as double)), style: AppTextStyles.h4),
                        IconButton(icon: const Icon(Icons.close, size: 18), onPressed: () => setState(() => _items.removeAt(i))),
                      ],
                    ),
                  );
                }),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
                child: Column(
                  children: [
                    _totalRow('Subtotal', _subtotal),
                    if (_discount > 0) _totalRow('Discount', -_discountAmt),
                    if (_taxRate > 0) _totalRow('Tax (${_taxRate.toStringAsFixed(0)}%)', _taxAmt),
                    const Divider(),
                    _totalRow('Total', _total, bold: true),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              AppTextField(controller: _notesCtrl, label: 'Notes', maxLines: 2),
              const SizedBox(height: 20),
              AttachmentPicker(
                uploaded: const [],
                onLocalAdded: (files) => setState(() => _attachments = files),
                onUploadedDeleted: (_) {},
              ),
              const SizedBox(height: 28),
              LoadingButton(label: 'Create Bill', isLoading: _loading, onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }

  Widget _totalRow(String label, double amount, {bool bold = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: bold ? AppTextStyles.h4 : AppTextStyles.body2),
        Text(AppFormatters.currency(amount), style: bold ? AppTextStyles.h4.copyWith(color: AppColors.primary) : AppTextStyles.body2),
      ],
    ),
  );
}

class _AddItemSheet extends StatefulWidget {
  final void Function(Map<String, dynamic>) onAdd;
  const _AddItemSheet({required this.onAdd});
  @override
  State<_AddItemSheet> createState() => _AddItemSheetState();
}

class _AddItemSheetState extends State<_AddItemSheet> {
  final _nameCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController(text: '1');
  final _priceCtrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(context).viewInsets.bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Add Item', style: AppTextStyles.h3),
          const SizedBox(height: 16),
          AppTextField(controller: _nameCtrl, label: 'Item Name', hint: 'Product or service'),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: AppTextField(controller: _qtyCtrl, label: 'Quantity', keyboardType: TextInputType.number)),
            const SizedBox(width: 12),
            Expanded(child: AppTextField(controller: _priceCtrl, label: 'Unit Price (LKR)', keyboardType: TextInputType.number)),
          ]),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                if (_nameCtrl.text.isEmpty || _priceCtrl.text.isEmpty) return;
                widget.onAdd({
                  'name': _nameCtrl.text,
                  'qty': double.tryParse(_qtyCtrl.text) ?? 1,
                  'price': double.tryParse(_priceCtrl.text) ?? 0,
                });
                Navigator.pop(context);
              },
              child: const Text('Add'),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Bill Detail ───────────────────────────────────────────────────────────────
class BillDetailPage extends ConsumerWidget {
  final String billId;
  const BillDetailPage({super.key, required this.billId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final billAsync = ref.watch(billDetailProvider(billId));

    return billAsync.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('Error: $e'))),
      data: (bill) {
        if (bill == null) return const Scaffold(body: Center(child: Text('Bill not found')));
        final repo = ref.read(billingRepositoryProvider);
        return Scaffold(
          appBar: AppBar(
            title: Text(bill.billNumber),
            actions: [
              // PDF download
              IconButton(
                icon: const Icon(Icons.picture_as_pdf_rounded),
                tooltip: 'Download PDF',
                onPressed: () async {
                  final url = bill.isShared
                      ? null // received bills use the public PDF route only if we have the token; skip for now
                      : repo.getPdfUrl(bill.id);
                  if (url == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('PDF not available for received bills')),
                    );
                    return;
                  }
                  final uri = Uri.parse(url);
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  }
                },
              ),
              // Share via QR (only for own bills)
              if (!bill.isShared)
                IconButton(
                  icon: const Icon(Icons.qr_code_rounded),
                  tooltip: 'Share via QR',
                  onPressed: () async {
                    try {
                      final svc = QRService(ref.read(dioProvider));
                      final result = await svc.generateBillQR(bill.id);
                      if (context.mounted) {
                        await showQrShareSheet(
                          context,
                          token: result.token,
                          type: result.type,
                          expiresAt: result.expiresAt,
                          title: bill.billNumber,
                          subtitle: '${bill.customerName} • ${AppFormatters.currency(bill.total)}',
                        );
                      }
                    } catch (e) {
                      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e'), backgroundColor: AppColors.error));
                    }
                  },
                ),
              // Edit/Delete menu — only for own bills
              if (!bill.isShared)
                PopupMenuButton(
                  itemBuilder: (_) => [
                    if (bill.status != 'paid') const PopupMenuItem(value: 'paid', child: Text('Mark as Paid')),
                    const PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: AppColors.error))),
                  ],
                  onSelected: (val) async {
                    if (val == 'paid') {
                      await ref.read(billsNotifierProvider.notifier).markPaid(bill.id);
                      ref.invalidate(billDetailProvider(billId));
                    } else if (val == 'delete') {
                      final ok = await showConfirmDialog(context, title: 'Delete Bill', message: 'This action cannot be undone.');
                      if (ok && context.mounted) {
                        await ref.read(billsNotifierProvider.notifier).delete(bill.id);
                        if (context.mounted) context.go('/billing');
                      }
                    }
                  },
                ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Received bill banner
                if (bill.isShared) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: AppColors.secondary.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.secondary.withOpacity(0.25)),
                    ),
                    child: Row(children: [
                      const Icon(Icons.inbox_rounded, color: AppColors.secondary, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          bill.sharedByName != null ? 'Received from ${bill.sharedByName}' : 'Received bill — read only',
                          style: const TextStyle(fontFamily: 'Poppins', fontSize: 12.5, color: AppColors.secondary, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ]),
                  ),
                ],
                Row(children: [
                  StatusBadge(label: bill.status.toUpperCase(), color: bill.statusColor, bgColor: bill.statusColor.withOpacity(0.1)),
                  const Spacer(),
                  Text(AppFormatters.date(bill.billDate), style: AppTextStyles.caption),
                ]),
                const SizedBox(height: 16),
                // Customer section with call button
                _Section('Customer', [
                  _Row('Name', bill.customerName),
                  if (bill.customerPhone != null && bill.customerPhone!.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        Text('Phone', style: AppTextStyles.body2),
                        GestureDetector(
                          onTap: () async {
                            final uri = Uri(scheme: 'tel', path: bill.customerPhone);
                            if (await canLaunchUrl(uri)) await launchUrl(uri);
                          },
                          child: Row(children: [
                            Text(bill.customerPhone!, style: AppTextStyles.body1.copyWith(fontWeight: FontWeight.w600, color: AppColors.primary)),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(6)),
                              child: const Icon(Icons.call_rounded, size: 14, color: AppColors.primary),
                            ),
                          ]),
                        ),
                      ]),
                    ),
                  ],
                  if (bill.customerAddress != null && bill.customerAddress!.isNotEmpty)
                    _Row('Address', bill.customerAddress!),
                ]),
                const SizedBox(height: 12),
                // Items table
                Container(
                  decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(children: [
                          Expanded(flex: 3, child: Text('Item', style: AppTextStyles.label)),
                          Expanded(child: Text('Qty', style: AppTextStyles.label, textAlign: TextAlign.center)),
                          Expanded(flex: 2, child: Text('Total', style: AppTextStyles.label, textAlign: TextAlign.right)),
                        ]),
                      ),
                      const Divider(height: 1),
                      ...bill.items.map((item) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        child: Row(children: [
                          Expanded(flex: 3, child: Text(item.name, style: AppTextStyles.body2)),
                          Expanded(child: Text(item.quantity.toStringAsFixed(0), style: AppTextStyles.body2, textAlign: TextAlign.center)),
                          Expanded(flex: 2, child: Text(AppFormatters.currency(item.total), style: AppTextStyles.body2, textAlign: TextAlign.right)),
                        ]),
                      )),
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(children: [
                          _TotalRow('Subtotal', bill.subtotal),
                          if (bill.discountValue > 0) _TotalRow('Discount', -bill.discountValue),
                          if (bill.taxRate > 0) _TotalRow('Tax (${bill.taxRate.toStringAsFixed(0)}%)', bill.total - bill.subtotal + bill.discountValue),
                          _TotalRow('Total', bill.total, bold: true, color: AppColors.primary),
                        ]),
                      ),
                    ],
                  ),
                ),
                if (bill.notes != null && bill.notes!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _Section('Notes', [Text(bill.notes!, style: AppTextStyles.body2)]),
                ],
                const SizedBox(height: 20),
                // Analytics toggle — received bills only
                if (bill.isShared) ...[
                  _AnalyticsToggleTile(bill: bill),
                  const SizedBox(height: 12),
                ],
                // Mark as Paid — own bills only
                if (!bill.isShared && bill.status != 'paid')
                  LoadingButton(
                    label: 'Mark as Paid',
                    isLoading: false,
                    color: AppColors.secondary,
                    icon: const Icon(Icons.check_circle_outline, color: Colors.white),
                    onPressed: () async {
                      await ref.read(billsNotifierProvider.notifier).markPaid(bill.id);
                      ref.invalidate(billDetailProvider(billId));
                    },
                  ),
                // PDF download button
                const SizedBox(height: 12),
                if (!bill.isShared)
                  OutlinedButton.icon(
                    onPressed: () async {
                      final url = repo.getPdfUrl(bill.id);
                      final uri = Uri.parse(url);
                      if (await canLaunchUrl(uri)) {
                        await launchUrl(uri, mode: LaunchMode.externalApplication);
                      }
                    },
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: const Text('Download PDF', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600)),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                      side: BorderSide(color: AppColors.border),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ── Analytics Toggle ──────────────────────────────────────────────────────────
class _AnalyticsToggleTile extends ConsumerStatefulWidget {
  final BillModel bill;
  const _AnalyticsToggleTile({required this.bill});
  @override
  ConsumerState<_AnalyticsToggleTile> createState() => _AnalyticsToggleTileState();
}

class _AnalyticsToggleTileState extends ConsumerState<_AnalyticsToggleTile> {
  late bool _included;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _included = widget.bill.includedInAnalytics;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(children: [
        const Icon(Icons.bar_chart_rounded, size: 20, color: AppColors.textSecondary),
        const SizedBox(width: 10),
        const Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Include in Analytics', style: TextStyle(fontFamily: 'Poppins', fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
            Text('Count this received bill in your revenue stats', style: TextStyle(fontFamily: 'Poppins', fontSize: 11.5, color: AppColors.textSecondary)),
          ]),
        ),
        if (_loading)
          const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
        else
          Switch(
            value: _included,
            onChanged: (val) async {
              setState(() => _loading = true);
              try {
                await ref.read(receivedBillsNotifierProvider.notifier).toggleAnalytics(widget.bill.id);
                setState(() { _included = val; _loading = false; });
              } catch (e) {
                setState(() => _loading = false);
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e'), backgroundColor: AppColors.error));
              }
            },
            activeColor: AppColors.secondary,
          ),
      ]),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _Section(this.title, this.children);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: AppColors.cardBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: AppTextStyles.label),
      const SizedBox(height: 8),
      ...children,
    ]),
  );
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  const _Row(this.label, this.value);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: AppTextStyles.body2),
      Text(value, style: AppTextStyles.body1.copyWith(fontWeight: FontWeight.w600)),
    ]),
  );
}

class _TotalRow extends StatelessWidget {
  final String label;
  final double amount;
  final bool bold;
  final Color? color;
  const _TotalRow(this.label, this.amount, {this.bold = false, this.color});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: bold ? AppTextStyles.h4 : AppTextStyles.body2),
      Text(AppFormatters.currency(amount), style: (bold ? AppTextStyles.h4 : AppTextStyles.body2).copyWith(color: color)),
    ]),
  );
}

// ── Inventory Picker Sheet ────────────────────────────────────────────────────
class _InventoryPickerSheet extends ConsumerStatefulWidget {
  final void Function(Map<String, dynamic>) onAdd;
  const _InventoryPickerSheet({required this.onAdd});
  @override
  ConsumerState<_InventoryPickerSheet> createState() => _InventoryPickerSheetState();
}

class _InventoryPickerSheetState extends ConsumerState<_InventoryPickerSheet> {
  String _search = '';
  InventoryModel? _selected;
  final _qtyCtrl    = TextEditingController(text: '1');
  final _priceCtrl  = TextEditingController();

  @override
  void dispose() { _qtyCtrl.dispose(); _priceCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final itemsAsync = ref.watch(inventoryNotifierProvider);

    return Padding(
      padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(context).viewInsets.bottom + 24),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(_selected == null ? 'Pick from Inventory' : 'Set Quantity', style: AppTextStyles.h3),
          const Spacer(),
          IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
        ]),
        const SizedBox(height: 12),

        if (_selected == null) ...[
          // Search
          TextField(
            decoration: InputDecoration(
              hintText: 'Search inventory…',
              prefixIcon: const Icon(Icons.search, size: 20),
              filled: true, fillColor: AppColors.surface,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: AppColors.border)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: AppColors.border)),
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
            ),
            style: const TextStyle(fontFamily: 'Poppins', fontSize: 13),
            onChanged: (v) => setState(() => _search = v),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 300,
            child: itemsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (items) {
                final filtered = items.where((i) =>
                  _search.isEmpty || i.name.toLowerCase().contains(_search.toLowerCase())
                ).toList();
                if (filtered.isEmpty) {
                  return const Center(child: Text('No items found', style: TextStyle(fontFamily: 'Poppins', color: AppColors.textHint)));
                }
                return ListView.builder(
                  itemCount: filtered.length,
                  itemBuilder: (_, i) {
                    final item = filtered[i];
                    final isLow = item.isLowStock;
                    return ListTile(
                      leading: Container(
                        width: 38, height: 38,
                        decoration: BoxDecoration(
                          color: isLow ? AppColors.warningLight : AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(Icons.inventory_2_rounded,
                            color: isLow ? AppColors.warning : AppColors.primary, size: 18),
                      ),
                      title: Text(item.name, style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 13.5)),
                      subtitle: Text(
                        '${item.quantity.toStringAsFixed(0)} ${item.unit} in stock${isLow ? ' • Low' : ''}',
                        style: TextStyle(fontFamily: 'Poppins', fontSize: 11.5,
                            color: isLow ? AppColors.warning : AppColors.textSecondary),
                      ),
                      trailing: item.sellingPrice != null
                          ? Text(AppFormatters.currency(item.sellingPrice!),
                              style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.primary))
                          : null,
                      onTap: () {
                        setState(() {
                          _selected = item;
                          _priceCtrl.text = item.sellingPrice?.toStringAsFixed(2) ?? '';
                        });
                      },
                    );
                  },
                );
              },
            ),
          ),
        ] else ...[
          // Confirm quantity for selected item
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.primary.withOpacity(0.2))),
            child: Row(children: [
              const Icon(Icons.inventory_2_rounded, color: AppColors.primary, size: 18),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_selected!.name, style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 13.5, color: AppColors.primary)),
                Text('Stock: ${_selected!.quantity.toStringAsFixed(0)} ${_selected!.unit}',
                    style: const TextStyle(fontFamily: 'Poppins', fontSize: 11.5, color: AppColors.primary)),
              ])),
              TextButton(onPressed: () => setState(() => _selected = null), child: const Text('Change')),
            ]),
          ),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: AppTextField(controller: _qtyCtrl, label: 'Quantity', keyboardType: TextInputType.number)),
            const SizedBox(width: 12),
            Expanded(child: AppTextField(controller: _priceCtrl, label: 'Selling Price (LKR)', keyboardType: TextInputType.number)),
          ]),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                final qty   = double.tryParse(_qtyCtrl.text) ?? 1;
                final price = double.tryParse(_priceCtrl.text) ?? (_selected!.sellingPrice ?? 0);
                widget.onAdd({
                  'name': _selected!.name,
                  'qty': qty,
                  'price': price,
                  'unit': _selected!.unit,
                  'inventoryId': _selected!.id,
                });
                Navigator.pop(context);
              },
              icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
              label: const Text('Add to Bill', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary, foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ]),
    );
  }
}

// ── Bill Import QR Scanner ────────────────────────────────────────────────────
class _BillImportScanPage extends StatefulWidget {
  const _BillImportScanPage();
  @override
  State<_BillImportScanPage> createState() => _BillImportScanPageState();
}

class _BillImportScanPageState extends State<_BillImportScanPage> {
  final MobileScannerController _ctrl = MobileScannerController();
  bool _processing = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_processing) return;
    final code = capture.barcodes.firstOrNull?.rawValue;
    if (code == null) return;
    final token = _extractToken(code);
    if (token == null) return;
    setState(() => _processing = true);
    _ctrl.stop();
    Navigator.pop(context, token);
  }

  String? _extractToken(String raw) {
    final uri = Uri.tryParse(raw);
    if (uri != null) {
      // Match /qr/view/<token> or /qr/bills/<token>
      final segs = uri.pathSegments;
      if (segs.length >= 2) {
        final idx = segs.indexOf('view');
        if (idx != -1 && idx + 1 < segs.length) return segs[idx + 1];
        final idx2 = segs.indexOf('bills');
        if (idx2 != -1 && idx2 + 1 < segs.length) return segs[idx2 + 1];
      }
    }
    // Bare 32-char hex token
    if (RegExp(r'^[a-f0-9]{32}$').hasMatch(raw)) return raw;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Scan Bill QR'),
        actions: [
          IconButton(icon: const Icon(Icons.flash_on_outlined), onPressed: () => _ctrl.toggleTorch()),
          IconButton(icon: const Icon(Icons.flip_camera_ios_outlined), onPressed: () => _ctrl.switchCamera()),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(controller: _ctrl, onDetect: _onDetect),
          Center(
            child: Container(
              width: 240, height: 240,
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.secondary, width: 3),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          Positioned(
            bottom: 60, left: 0, right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(30)),
                child: const Text('Point at a TrackMe Bill QR code', style: TextStyle(color: Colors.white, fontFamily: 'Poppins', fontSize: 14), textAlign: TextAlign.center),
              ),
            ),
          ),
          if (_processing)
            Container(
              color: Colors.black54,
              child: const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                CircularProgressIndicator(color: Colors.white),
                SizedBox(height: 16),
                Text('Importing…', style: TextStyle(color: Colors.white, fontFamily: 'Poppins', fontSize: 14)),
              ])),
            ),
        ],
      ),
    );
  }
}

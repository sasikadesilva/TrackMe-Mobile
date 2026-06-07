import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../data/models/inventory_model.dart';
import '../../data/repositories/inventory_repository.dart';

// ── Inventory List ────────────────────────────────────────────────────────────
class InventoryListPage extends ConsumerStatefulWidget {
  const InventoryListPage({super.key});
  @override
  ConsumerState<InventoryListPage> createState() => _InventoryListPageState();
}

class _InventoryListPageState extends ConsumerState<InventoryListPage> {
  bool _lowStockOnly = false;
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final itemsAsync = ref.watch(inventoryNotifierProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Inventory'),
        actions: [
          IconButton(
            icon: Icon(_lowStockOnly ? Icons.warning_rounded : Icons.warning_outlined,
                color: _lowStockOnly ? AppColors.warning : null),
            tooltip: 'Low Stock',
            onPressed: () => setState(() => _lowStockOnly = !_lowStockOnly),
          ),
          IconButton(
            icon: const Icon(Icons.add_rounded),
            tooltip: 'Add Item',
            onPressed: () => _showAddEdit(context),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search items…',
                prefixIcon: const Icon(Icons.search, size: 20),
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColors.border)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColors.border)),
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                hintStyle: const TextStyle(fontFamily: 'Poppins', fontSize: 13, color: AppColors.textHint),
              ),
              style: const TextStyle(fontFamily: 'Poppins', fontSize: 13),
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: itemsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (items) {
                var filtered = items.where((i) {
                  if (_lowStockOnly && !i.isLowStock) return false;
                  if (_search.isNotEmpty && !i.name.toLowerCase().contains(_search.toLowerCase())) return false;
                  return true;
                }).toList();

                if (filtered.isEmpty) {
                  return Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.inventory_2_outlined, size: 56, color: AppColors.textHint.withOpacity(0.5)),
                      const SizedBox(height: 12),
                      Text(_lowStockOnly ? 'No low-stock items' : 'No inventory items yet',
                          style: const TextStyle(fontFamily: 'Poppins', fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
                      if (!_lowStockOnly) ...[
                        const SizedBox(height: 6),
                        const Text('Add your products or ingredients to track stock',
                            style: TextStyle(fontFamily: 'Poppins', fontSize: 12.5, color: AppColors.textHint), textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () => _showAddEdit(context),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Add First Item', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600)),
                          style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                        ),
                      ],
                    ]),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () => ref.read(inventoryNotifierProvider.notifier).refresh(),
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) => _InventoryCard(
                      item: filtered[i],
                      onEdit: () => _showAddEdit(context, item: filtered[i]),
                      onAdjust: () => _showAdjustStock(context, filtered[i]),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddEdit(context),
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Add Item', style: TextStyle(color: Colors.white, fontFamily: 'Poppins', fontWeight: FontWeight.w600)),
      ),
    );
  }

  Future<void> _showAddEdit(BuildContext context, {InventoryModel? item}) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _AddEditItemSheet(item: item),
    );
  }

  Future<void> _showAdjustStock(BuildContext context, InventoryModel item) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _AdjustStockSheet(item: item),
    );
  }
}

// ── Inventory Card ────────────────────────────────────────────────────────────
class _InventoryCard extends StatelessWidget {
  final InventoryModel item;
  final VoidCallback onEdit;
  final VoidCallback onAdjust;
  const _InventoryCard({required this.item, required this.onEdit, required this.onAdjust});

  @override
  Widget build(BuildContext context) {
    final isLow = item.isLowStock;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isLow ? AppColors.warning.withOpacity(0.4) : AppColors.border, width: isLow ? 1.5 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Container(
              width: 46, height: 46,
              decoration: BoxDecoration(
                color: isLow ? AppColors.warningLight : AppColors.primaryLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.inventory_2_rounded,
                color: isLow ? AppColors.warning : AppColors.primary,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(item.name, style: AppTextStyles.h4, overflow: TextOverflow.ellipsis)),
                  if (isLow)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(color: AppColors.warningLight, borderRadius: BorderRadius.circular(8)),
                      child: const Text('LOW', style: TextStyle(fontFamily: 'Poppins', fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.warning)),
                    ),
                ]),
                if (item.category != null)
                  Text(item.category!, style: AppTextStyles.caption.copyWith(color: AppColors.primary)),
                const SizedBox(height: 2),
                Row(children: [
                  Text('${item.quantity.toStringAsFixed(item.quantity % 1 == 0 ? 0 : 1)} ${item.unit}',
                      style: AppTextStyles.body2.copyWith(fontWeight: FontWeight.w600)),
                  if (item.sellingPrice != null) ...[
                    const SizedBox(width: 8),
                    Text('• ${AppFormatters.currency(item.sellingPrice!)}', style: AppTextStyles.caption),
                  ],
                ]),
              ]),
            ),
            IconButton(
              icon: const Icon(Icons.add_circle_outline_rounded, color: AppColors.primary, size: 24),
              tooltip: 'Adjust Stock',
              onPressed: onAdjust,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ]),
        ),
      ),
    );
  }
}

// ── Add / Edit Sheet ──────────────────────────────────────────────────────────
class _AddEditItemSheet extends ConsumerStatefulWidget {
  final InventoryModel? item;
  const _AddEditItemSheet({this.item});
  @override
  ConsumerState<_AddEditItemSheet> createState() => _AddEditItemSheetState();
}

class _AddEditItemSheetState extends ConsumerState<_AddEditItemSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _categoryCtrl;
  late final TextEditingController _unitCtrl;
  late final TextEditingController _qtyCtrl;
  late final TextEditingController _lowStockCtrl;
  late final TextEditingController _sellPriceCtrl;
  late final TextEditingController _buyPriceCtrl;
  bool _loading = false;

  static const _unitOptions = ['pcs', 'kg', 'g', 'L', 'mL', 'box', 'pack', 'bottle', 'bag'];
  static const _categories  = ['Food', 'Beverages', 'Supplies', 'Ingredients', 'Packaging', 'Other'];

  @override
  void initState() {
    super.initState();
    final i = widget.item;
    _nameCtrl     = TextEditingController(text: i?.name ?? '');
    _descCtrl     = TextEditingController(text: i?.description ?? '');
    _categoryCtrl = TextEditingController(text: i?.category ?? '');
    _unitCtrl     = TextEditingController(text: i?.unit ?? 'pcs');
    _qtyCtrl      = TextEditingController(text: i != null ? i.quantity.toStringAsFixed(i.quantity % 1 == 0 ? 0 : 1) : '0');
    _lowStockCtrl = TextEditingController(text: i != null ? i.lowStockAlert.toStringAsFixed(0) : '5');
    _sellPriceCtrl = TextEditingController(text: i?.sellingPrice?.toStringAsFixed(2) ?? '');
    _buyPriceCtrl  = TextEditingController(text: i?.buyingPrice?.toStringAsFixed(2) ?? '');
  }

  @override
  void dispose() {
    for (final c in [_nameCtrl, _descCtrl, _categoryCtrl, _unitCtrl, _qtyCtrl, _lowStockCtrl, _sellPriceCtrl, _buyPriceCtrl]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    final data = {
      'name': _nameCtrl.text.trim(),
      if (_descCtrl.text.isNotEmpty) 'description': _descCtrl.text.trim(),
      if (_categoryCtrl.text.isNotEmpty) 'category': _categoryCtrl.text.trim(),
      'unit': _unitCtrl.text.trim().isEmpty ? 'pcs' : _unitCtrl.text.trim(),
      'quantity': double.tryParse(_qtyCtrl.text) ?? 0,
      'lowStockAlert': double.tryParse(_lowStockCtrl.text) ?? 5,
      if (_sellPriceCtrl.text.isNotEmpty) 'sellingPrice': double.tryParse(_sellPriceCtrl.text),
      if (_buyPriceCtrl.text.isNotEmpty) 'buyingPrice': double.tryParse(_buyPriceCtrl.text),
    };
    try {
      if (widget.item != null) {
        await ref.read(inventoryNotifierProvider.notifier).editItem(widget.item!.id, data);
      } else {
        await ref.read(inventoryNotifierProvider.notifier).create(data);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e'), backgroundColor: AppColors.error));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Item?', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700)),
        content: const Text('This item will be removed from your inventory.', style: TextStyle(fontFamily: 'Poppins')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white),
            child: const Text('Delete', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await ref.read(inventoryNotifierProvider.notifier).delete(widget.item!.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.item != null;
    return Padding(
      padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(context).viewInsets.bottom + 24),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(isEdit ? 'Edit Item' : 'Add Item', style: AppTextStyles.h3),
              const Spacer(),
              if (isEdit)
                IconButton(icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error), onPressed: _delete),
              IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
            ]),
            const SizedBox(height: 16),
            AppTextField(controller: _nameCtrl, label: 'Item Name *', hint: 'e.g. Rice, Tomato Sauce', prefixIcon: Icons.inventory_2_outlined,
                validator: (v) => v!.isEmpty ? 'Required' : null),
            const SizedBox(height: 12),
            // Category dropdown-like field with chips
            Text('Category', style: AppTextStyles.label),
            const SizedBox(height: 6),
            Wrap(spacing: 8, runSpacing: 6, children: _categories.map((cat) {
              final selected = _categoryCtrl.text == cat;
              return GestureDetector(
                onTap: () => setState(() => _categoryCtrl.text = selected ? '' : cat),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.primary : AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: selected ? AppColors.primary : AppColors.border),
                  ),
                  child: Text(cat, style: TextStyle(fontFamily: 'Poppins', fontSize: 12.5, fontWeight: FontWeight.w500,
                      color: selected ? Colors.white : AppColors.textSecondary)),
                ),
              );
            }).toList()),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(child: AppTextField(controller: _qtyCtrl, label: 'Stock Quantity', keyboardType: TextInputType.number)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Unit', style: AppTextStyles.label),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    value: _unitOptions.contains(_unitCtrl.text) ? _unitCtrl.text : 'pcs',
                    decoration: InputDecoration(
                      filled: true, fillColor: AppColors.surface,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: AppColors.border)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: AppColors.border)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                    style: const TextStyle(fontFamily: 'Poppins', fontSize: 13, color: AppColors.textPrimary),
                    items: _unitOptions.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
                    onChanged: (v) => setState(() => _unitCtrl.text = v ?? 'pcs'),
                  ),
                ]),
              ),
            ]),
            const SizedBox(height: 12),
            AppTextField(controller: _lowStockCtrl, label: 'Low Stock Alert (threshold)', hint: '5', keyboardType: TextInputType.number,
                prefixIcon: Icons.warning_outlined),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: AppTextField(controller: _sellPriceCtrl, label: 'Selling Price (LKR)', hint: '0.00', keyboardType: TextInputType.number, prefixIcon: Icons.sell_outlined)),
              const SizedBox(width: 12),
              Expanded(child: AppTextField(controller: _buyPriceCtrl, label: 'Cost Price (LKR)', hint: '0.00', keyboardType: TextInputType.number, prefixIcon: Icons.shopping_bag_outlined)),
            ]),
            const SizedBox(height: 12),
            AppTextField(controller: _descCtrl, label: 'Description (optional)', hint: 'Notes about this item', maxLines: 2),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _loading ? null : _submit,
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                child: _loading
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text(isEdit ? 'Save Changes' : 'Add to Inventory',
                        style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 15)),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

// ── Adjust Stock Sheet ────────────────────────────────────────────────────────
class _AdjustStockSheet extends ConsumerStatefulWidget {
  final InventoryModel item;
  const _AdjustStockSheet({required this.item});
  @override
  ConsumerState<_AdjustStockSheet> createState() => _AdjustStockSheetState();
}

class _AdjustStockSheetState extends ConsumerState<_AdjustStockSheet> {
  final _ctrl = TextEditingController();
  bool _isAdd = true;
  bool _loading = false;

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  Future<void> _submit() async {
    final value = double.tryParse(_ctrl.text);
    if (value == null || value <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter a valid amount')));
      return;
    }
    setState(() => _loading = true);
    try {
      await ref.read(inventoryNotifierProvider.notifier).adjustStock(widget.item.id, _isAdd ? value : -value);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e'), backgroundColor: AppColors.error));
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(context).viewInsets.bottom + 24),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text('Adjust Stock', style: AppTextStyles.h3),
          const Spacer(),
          IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
        ]),
        const SizedBox(height: 4),
        Text(widget.item.name, style: AppTextStyles.body2.copyWith(color: AppColors.textSecondary)),
        Text('Current: ${widget.item.quantity.toStringAsFixed(widget.item.quantity % 1 == 0 ? 0 : 1)} ${widget.item.unit}',
            style: AppTextStyles.h4.copyWith(color: AppColors.primary)),
        const SizedBox(height: 16),
        // Toggle add/remove
        Row(children: [
          Expanded(child: GestureDetector(
            onTap: () => setState(() => _isAdd = true),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: _isAdd ? AppColors.secondary : AppColors.surface,
                borderRadius: const BorderRadius.horizontal(left: Radius.circular(10)),
                border: Border.all(color: _isAdd ? AppColors.secondary : AppColors.border),
              ),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.add_circle_outline, size: 16, color: _isAdd ? Colors.white : AppColors.textSecondary),
                const SizedBox(width: 6),
                Text('Add Stock', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 13,
                    color: _isAdd ? Colors.white : AppColors.textSecondary)),
              ]),
            ),
          )),
          Expanded(child: GestureDetector(
            onTap: () => setState(() => _isAdd = false),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: !_isAdd ? AppColors.error : AppColors.surface,
                borderRadius: const BorderRadius.horizontal(right: Radius.circular(10)),
                border: Border.all(color: !_isAdd ? AppColors.error : AppColors.border),
              ),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.remove_circle_outline, size: 16, color: !_isAdd ? Colors.white : AppColors.textSecondary),
                const SizedBox(width: 6),
                Text('Remove', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 13,
                    color: !_isAdd ? Colors.white : AppColors.textSecondary)),
              ]),
            ),
          )),
        ]),
        const SizedBox(height: 14),
        TextField(
          controller: _ctrl,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: InputDecoration(
            hintText: 'Amount (${widget.item.unit})',
            filled: true, fillColor: AppColors.surface,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: AppColors.border)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: AppColors.border)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
          style: const TextStyle(fontFamily: 'Poppins', fontSize: 15),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _loading ? null : _submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: _isAdd ? AppColors.secondary : AppColors.error,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: _loading
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Text(_isAdd ? 'Add to Stock' : 'Remove from Stock',
                    style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 15)),
          ),
        ),
      ]),
    );
  }
}

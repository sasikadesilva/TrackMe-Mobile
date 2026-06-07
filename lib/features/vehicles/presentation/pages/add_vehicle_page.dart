import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../data/repositories/vehicle_repository.dart';

// ── Add Vehicle Page ─────────────────────────────────────────────────────────
class AddVehiclePage extends ConsumerStatefulWidget {
  const AddVehiclePage({super.key});
  @override
  ConsumerState<AddVehiclePage> createState() => _AddVehiclePageState();
}

class _AddVehiclePageState extends ConsumerState<AddVehiclePage> {
  final _formKey = GlobalKey<FormState>();
  final _makeCtrl = TextEditingController();
  final _modelCtrl = TextEditingController();
  final _yearCtrl = TextEditingController();
  final _plateCtrl = TextEditingController();
  final _colorCtrl = TextEditingController();
  final _mileageCtrl = TextEditingController();
  String _fuelType = 'petrol';
  String _vehicleType = 'car';
  bool _loading = false;

  @override
  void dispose() {
    for (final c in [_makeCtrl, _modelCtrl, _yearCtrl, _plateCtrl, _colorCtrl, _mileageCtrl]) c.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ref.read(vehiclesNotifierProvider.notifier).create({
        'make': _makeCtrl.text.trim(),
        'model': _modelCtrl.text.trim(),
        'year': int.parse(_yearCtrl.text),
        'plateNumber': _plateCtrl.text.trim().toUpperCase(),
        'color': _colorCtrl.text.trim(),
        'fuelType': _fuelType,
        'vehicleType': _vehicleType,
        'currentMileage': int.tryParse(_mileageCtrl.text) ?? 0,
      });
      if (mounted) context.go('/vehicles');
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: AppColors.error),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Vehicle')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              AppTextField(controller: _makeCtrl, label: 'Make', hint: 'Toyota', prefixIcon: Icons.directions_car_outlined, validator: (v) => v!.isEmpty ? 'Required' : null),
              const SizedBox(height: 14),
              AppTextField(controller: _modelCtrl, label: 'Model', hint: 'Corolla', prefixIcon: Icons.directions_car_filled_outlined, validator: (v) => v!.isEmpty ? 'Required' : null),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(child: AppTextField(controller: _yearCtrl, label: 'Year', hint: '2020', keyboardType: TextInputType.number, validator: (v) => v!.isEmpty ? 'Required' : null)),
                const SizedBox(width: 12),
                Expanded(child: AppTextField(controller: _plateCtrl, label: 'Plate Number', hint: 'CAB-1234', validator: (v) => v!.isEmpty ? 'Required' : null)),
              ]),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(child: AppTextField(controller: _colorCtrl, label: 'Color', hint: 'White')),
                const SizedBox(width: 12),
                Expanded(child: AppTextField(controller: _mileageCtrl, label: 'Current Mileage (km)', hint: '45000', keyboardType: TextInputType.number)),
              ]),
              const SizedBox(height: 16),
              _DropdownField(label: 'Vehicle Type', value: _vehicleType, items: const {'car': 'Car', 'van': 'Van', 'truck': 'Truck', 'motorcycle': 'Motorcycle', 'bus': 'Bus', 'three_wheel': 'Three-Wheel', 'other': 'Other'}, onChanged: (v) => setState(() => _vehicleType = v!)),
              const SizedBox(height: 14),
              _DropdownField(label: 'Fuel Type', value: _fuelType, items: const {'petrol': 'Petrol', 'diesel': 'Diesel', 'electric': 'Electric', 'hybrid': 'Hybrid', 'other': 'Other'}, onChanged: (v) => setState(() => _fuelType = v!)),
              const SizedBox(height: 28),
              LoadingButton(label: 'Add Vehicle', isLoading: _loading, onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Add Service Page ─────────────────────────────────────────────────────────
class AddServicePage extends ConsumerStatefulWidget {
  final String vehicleId;
  const AddServicePage({super.key, required this.vehicleId});
  @override
  ConsumerState<AddServicePage> createState() => _AddServicePageState();
}

class _AddServicePageState extends ConsumerState<AddServicePage> {
  final _formKey = GlobalKey<FormState>();
  final _descCtrl = TextEditingController();
  final _costCtrl = TextEditingController();
  final _mileageCtrl = TextEditingController();
  final _serviceCenterCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  DateTime _date = DateTime.now();
  String _serviceType = 'other';
  bool _loading = false;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ref.read(vehicleRepositoryProvider).addService(widget.vehicleId, {
        'date': _date.toIso8601String(),
        'description': _descCtrl.text.trim(),
        'cost': double.tryParse(_costCtrl.text) ?? 0,
        'serviceType': _serviceType,
        'mileage': int.tryParse(_mileageCtrl.text),
        'serviceCenter': _serviceCenterCtrl.text.trim(),
        'notes': _notesCtrl.text.trim(),
      });
      ref.invalidate(vehicleDetailProvider(widget.vehicleId));
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: AppColors.error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Service Record')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              AppTextField(
                controller: TextEditingController(text: '${_date.day}/${_date.month}/${_date.year}'),
                label: 'Date', readOnly: true,
                prefixIcon: Icons.calendar_today_outlined,
                onTap: () async {
                  final picked = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2000), lastDate: DateTime.now());
                  if (picked != null) setState(() => _date = picked);
                },
              ),
              const SizedBox(height: 14),
              AppTextField(controller: _descCtrl, label: 'Description', hint: 'Oil change & filter replacement', validator: (v) => v!.isEmpty ? 'Required' : null),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(child: AppTextField(controller: _costCtrl, label: 'Cost (LKR)', hint: '5000', keyboardType: TextInputType.number)),
                const SizedBox(width: 12),
                Expanded(child: AppTextField(controller: _mileageCtrl, label: 'Mileage (km)', hint: '45000', keyboardType: TextInputType.number)),
              ]),
              const SizedBox(height: 14),
              _DropdownField(label: 'Service Type', value: _serviceType, items: const {'oil_change': 'Oil Change', 'tire_rotation': 'Tire Rotation', 'brake_service': 'Brake Service', 'full_service': 'Full Service', 'repair': 'Repair', 'other': 'Other'}, onChanged: (v) => setState(() => _serviceType = v!)),
              const SizedBox(height: 14),
              AppTextField(controller: _serviceCenterCtrl, label: 'Service Center', hint: 'City Auto Service'),
              const SizedBox(height: 14),
              AppTextField(controller: _notesCtrl, label: 'Notes', maxLines: 3),
              const SizedBox(height: 28),
              LoadingButton(label: 'Save Service Record', isLoading: _loading, onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Add Document Page ─────────────────────────────────────────────────────────
class AddDocumentPage extends ConsumerStatefulWidget {
  final String vehicleId;
  const AddDocumentPage({super.key, required this.vehicleId});
  @override
  ConsumerState<AddDocumentPage> createState() => _AddDocumentPageState();
}

class _AddDocumentPageState extends ConsumerState<AddDocumentPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  String _type = 'insurance';
  DateTime? _issueDate;
  DateTime? _expiryDate;
  bool _loading = false;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ref.read(vehicleRepositoryProvider).addDocument(widget.vehicleId, {
        'type': _type,
        'name': _nameCtrl.text.trim(),
        if (_issueDate != null) 'issueDate': _issueDate!.toIso8601String(),
        if (_expiryDate != null) 'expiryDate': _expiryDate!.toIso8601String(),
        'notes': _notesCtrl.text.trim(),
      });
      ref.invalidate(vehicleDetailProvider(widget.vehicleId));
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: AppColors.error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Document')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              _DropdownField(label: 'Document Type', value: _type, items: const {'insurance': 'Insurance', 'revenue_license': 'Revenue License', 'emission_test': 'Emission Test', 'fitness_certificate': 'Fitness Certificate', 'other': 'Other'}, onChanged: (v) => setState(() => _type = v!)),
              const SizedBox(height: 14),
              AppTextField(controller: _nameCtrl, label: 'Document Name', hint: 'Vehicle Insurance 2024', validator: (v) => v!.isEmpty ? 'Required' : null),
              const SizedBox(height: 14),
              _DatePickerField(label: 'Issue Date', value: _issueDate, onPick: (d) => setState(() => _issueDate = d)),
              const SizedBox(height: 14),
              _DatePickerField(label: 'Expiry Date', value: _expiryDate, onPick: (d) => setState(() => _expiryDate = d)),
              const SizedBox(height: 14),
              AppTextField(controller: _notesCtrl, label: 'Notes', maxLines: 2),
              const SizedBox(height: 28),
              LoadingButton(label: 'Save Document', isLoading: _loading, onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Helpers ───────────────────────────────────────────────────────────────────
class _DropdownField extends StatelessWidget {
  final String label;
  final String value;
  final Map<String, String> items;
  final void Function(String?) onChanged;

  const _DropdownField({required this.label, required this.value, required this.items, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.label),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          value: value,
          onChanged: onChanged,
          decoration: const InputDecoration(),
          items: items.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
        ),
      ],
    );
  }
}

class _DatePickerField extends StatelessWidget {
  final String label;
  final DateTime? value;
  final void Function(DateTime) onPick;

  const _DatePickerField({required this.label, this.value, required this.onPick});

  @override
  Widget build(BuildContext context) {
    final ctrl = TextEditingController(
      text: value != null ? '${value!.day}/${value!.month}/${value!.year}' : '',
    );
    return AppTextField(
      controller: ctrl,
      label: label,
      hint: 'DD/MM/YYYY',
      readOnly: true,
      prefixIcon: Icons.calendar_today_outlined,
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: value ?? DateTime.now(),
          firstDate: DateTime(2000),
          lastDate: DateTime(2030),
        );
        if (picked != null) onPick(picked);
      },
    );
  }
}

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../../../../core/theme/app_theme.dart';

/// Scanned data extracted from the bill photo
class ScannedBillData {
  final String? customerName;
  final String? customerPhone;
  final String? totalAmount;
  final List<Map<String, dynamic>> items;
  final String rawText;

  const ScannedBillData({
    this.customerName,
    this.customerPhone,
    this.totalAmount,
    required this.items,
    required this.rawText,
  });
}

class BillScanPage extends StatefulWidget {
  const BillScanPage({super.key});

  @override
  State<BillScanPage> createState() => _BillScanPageState();
}

class _BillScanPageState extends State<BillScanPage> {
  final _picker = ImagePicker();
  final _recognizer = TextRecognizer(script: TextRecognitionScript.latin);

  File? _image;
  bool _processing = false;
  ScannedBillData? _result;
  String? _error;

  @override
  void dispose() {
    _recognizer.close();
    super.dispose();
  }

  Future<void> _capture(ImageSource source) async {
    final picked = await _picker.pickImage(source: source, imageQuality: 90);
    if (picked == null) return;

    setState(() { _image = File(picked.path); _processing = true; _error = null; _result = null; });

    try {
      final inputImage = InputImage.fromFile(_image!);
      final recognized = await _recognizer.processImage(inputImage);
      final data = _parseText(recognized.text);
      setState(() { _result = data; _processing = false; });
    } catch (e) {
      setState(() { _error = 'Failed to read text: $e'; _processing = false; });
    }
  }

  ScannedBillData _parseText(String text) {
    final lines = text.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();

    // Extract phone number
    final phoneReg = RegExp(r'(\+?94|0)?[17][0-9]{8}');
    String? phone;
    for (final l in lines) {
      final m = phoneReg.firstMatch(l.replaceAll(' ', ''));
      if (m != null) { phone = m.group(0); break; }
    }

    // Extract total — line containing "total" keyword followed by a number
    final totalReg = RegExp(r'total[^0-9]*([0-9,]+\.?[0-9]*)', caseSensitive: false);
    String? total;
    for (final l in lines) {
      final m = totalReg.firstMatch(l);
      if (m != null) { total = m.group(1)?.replaceAll(',', ''); break; }
    }

    // Extract items — lines with a number that look like "Item name ... price"
    final itemReg = RegExp(r'^(.+?)\s+([0-9,]+\.?[0-9]*)$');
    final items = <Map<String, dynamic>>[];
    for (final l in lines) {
      if (RegExp(r'total|subtotal|tax|discount|change|due|balance', caseSensitive: false).hasMatch(l)) continue;
      final m = itemReg.firstMatch(l);
      if (m != null) {
        final price = double.tryParse(m.group(2)!.replaceAll(',', ''));
        if (price != null && price > 0 && price < 1000000) {
          items.add({
            'name': m.group(1)!.trim(),
            'qty': 1.0,
            'price': price,
            'unit': 'pcs',
          });
        }
      }
    }

    // Customer name: often on the first few lines, not a phone, not "bill", not digits-only
    String? name;
    final skipWords = RegExp(r'^(bill|invoice|receipt|date|no|tax|gst|total|amount|to|from|thank|phone|tel|mob)$', caseSensitive: false);
    for (final l in lines.take(6)) {
      if (l.length < 3 || l.length > 50) continue;
      if (RegExp(r'[0-9]{3,}').hasMatch(l)) continue;
      if (skipWords.hasMatch(l.toLowerCase())) continue;
      if (!l.contains(RegExp(r'[a-zA-Z]'))) continue;
      name = l;
      break;
    }

    return ScannedBillData(
      customerName: name,
      customerPhone: phone,
      totalAmount: total,
      items: items,
      rawText: text,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Scan Bill'),
        actions: [
          if (_result != null)
            TextButton(
              onPressed: () => Navigator.pop(context, _result),
              child: const Text('Use Data', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Instructions
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: AppColors.primary, size: 20),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Take a clear photo of the bill or receipt. TrackMe will try to read customer info, items, and total.',
                      style: TextStyle(fontFamily: 'Poppins', fontSize: 12.5, color: AppColors.primary),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Camera buttons
            Row(children: [
              Expanded(child: _CaptureButton(
                icon: Icons.camera_alt_outlined,
                label: 'Take Photo',
                onTap: () => _capture(ImageSource.camera),
              )),
              const SizedBox(width: 12),
              Expanded(child: _CaptureButton(
                icon: Icons.photo_library_outlined,
                label: 'From Gallery',
                onTap: () => _capture(ImageSource.gallery),
              )),
            ]),

            // Preview
            if (_image != null) ...[
              const SizedBox(height: 20),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(_image!, height: 200, width: double.infinity, fit: BoxFit.cover),
              ),
            ],

            // Processing
            if (_processing) ...[
              const SizedBox(height: 24),
              const Center(child: Column(children: [
                CircularProgressIndicator(),
                SizedBox(height: 12),
                Text('Reading bill…', style: TextStyle(fontFamily: 'Poppins', fontSize: 13, color: AppColors.textSecondary)),
              ])),
            ],

            // Error
            if (_error != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.errorLight, borderRadius: BorderRadius.circular(8)),
                child: Text(_error!, style: const TextStyle(fontFamily: 'Poppins', fontSize: 13, color: AppColors.error)),
              ),
            ],

            // Results
            if (_result != null) ...[
              const SizedBox(height: 24),
              Text('Extracted Data', style: AppTextStyles.h4),
              const SizedBox(height: 12),

              _ResultCard(label: 'Customer Name',  value: _result!.customerName  ?? '(not found)'),
              _ResultCard(label: 'Phone',          value: _result!.customerPhone ?? '(not found)'),
              _ResultCard(label: 'Total Amount',   value: _result!.totalAmount   ?? '(not found)'),

              if (_result!.items.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text('Items Found (${_result!.items.length})', style: AppTextStyles.body2.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                ..._result!.items.map((item) => Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(8), border: Border.all(color: AppColors.border)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(child: Text(item['name'], style: const TextStyle(fontFamily: 'Poppins', fontSize: 13))),
                      Text('LKR ${item['price']}', style: const TextStyle(fontFamily: 'Poppins', fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primary)),
                    ],
                  ),
                )),
              ],

              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context, _result),
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Use This Data', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600)),
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
                ),
              ),

              // Show raw text for review
              const SizedBox(height: 16),
              ExpansionTile(
                title: const Text('Raw OCR Text', style: TextStyle(fontFamily: 'Poppins', fontSize: 13, color: AppColors.textSecondary)),
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(8)),
                    child: Text(_result!.rawText, style: const TextStyle(fontFamily: 'monospace', fontSize: 11, color: AppColors.textSecondary)),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CaptureButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _CaptureButton({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6, offset: const Offset(0, 2))],
        ),
        child: Column(
          children: [
            Icon(icon, color: AppColors.primary, size: 28),
            const SizedBox(height: 8),
            Text(label, style: const TextStyle(fontFamily: 'Poppins', fontSize: 12.5, fontWeight: FontWeight.w500, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  final String label;
  final String value;
  const _ResultCard({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.border)),
      child: Row(
        children: [
          SizedBox(width: 110, child: Text(label, style: const TextStyle(fontFamily: 'Poppins', fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w500))),
          Expanded(child: Text(value, style: const TextStyle(fontFamily: 'Poppins', fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary))),
        ],
      ),
    );
  }
}

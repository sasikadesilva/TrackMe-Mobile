import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/services/qr_service.dart';
import '../../../../core/theme/app_theme.dart';

class VehicleTransferScannerPage extends ConsumerStatefulWidget {
  const VehicleTransferScannerPage({super.key});

  @override
  ConsumerState<VehicleTransferScannerPage> createState() => _VehicleTransferScannerPageState();
}

class _VehicleTransferScannerPageState extends ConsumerState<VehicleTransferScannerPage> {
  final MobileScannerController _ctrl = MobileScannerController();
  bool _processing = false;
  bool _done = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_processing || _done) return;
    final code = capture.barcodes.firstOrNull?.rawValue;
    if (code == null) return;

    // Extract token from URL or bare token
    final token = _extractToken(code);
    if (token == null) return;

    setState(() => _processing = true);
    await _ctrl.stop();

    try {
      // Preview vehicle info before claiming
      final svc = QRService(ref.read(dioProvider));
      final data = await svc.getQRContent(token);

      if (!mounted) return;

      final snapshot = data['snapshot'] as Map<String, dynamic>? ?? {};
      final isUsed = data['used'] == true;

      if (isUsed) {
        _showError('This transfer QR has already been used.');
        return;
      }

      // Show confirmation dialog
      final confirmed = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _TransferConfirmDialog(snapshot: snapshot),
      );

      if (confirmed != true) {
        setState(() => _processing = false);
        _ctrl.start();
        return;
      }

      // Execute transfer
      final result = await svc.claimVehicle(token);
      setState(() { _processing = false; _done = true; });

      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (_) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64, height: 64,
                decoration: BoxDecoration(color: AppColors.secondaryLight, shape: BoxShape.circle),
                child: const Icon(Icons.check_circle_outline, color: AppColors.secondary, size: 36),
              ),
              const SizedBox(height: 16),
              Text('Vehicle Transferred!', style: AppTextStyles.h3, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(
                '${snapshot['year'] ?? ''} ${snapshot['make'] ?? ''} ${snapshot['model'] ?? ''} is now in your account.',
                style: AppTextStyles.body2, textAlign: TextAlign.center,
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () { Navigator.pop(context); context.go('/vehicles'); },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 44)),
              child: const Text('Go to My Vehicles', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );
    } catch (e) {
      _showError(e.toString().replaceAll('DioException', '').replaceAll('[', '').replaceAll(']', '').trim());
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    setState(() => _processing = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: AppColors.error, duration: const Duration(seconds: 4)),
    );
    _ctrl.start();
  }

  String? _extractToken(String raw) {
    // Handle deep link or full URL: .../qr/claim/<token>
    final uri = Uri.tryParse(raw);
    if (uri != null && uri.pathSegments.length >= 2) {
      final idx = uri.pathSegments.indexOf('claim');
      if (idx != -1 && idx + 1 < uri.pathSegments.length) {
        return uri.pathSegments[idx + 1];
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
        title: const Text('Scan Transfer QR'),
        actions: [
          IconButton(icon: const Icon(Icons.flash_on_outlined), onPressed: () => _ctrl.toggleTorch()),
          IconButton(icon: const Icon(Icons.flip_camera_ios_outlined), onPressed: () => _ctrl.switchCamera()),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(controller: _ctrl, onDetect: _onDetect),
          // Overlay frame
          Center(
            child: Container(
              width: 240, height: 240,
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.primary, width: 3),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          // Bottom label
          Positioned(
            bottom: 60, left: 0, right: 0,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                  decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(30)),
                  child: const Text('Point at a Vehicle Transfer QR code', style: TextStyle(color: Colors.white, fontFamily: 'Poppins', fontSize: 14), textAlign: TextAlign.center),
                ),
              ],
            ),
          ),
          // Processing overlay
          if (_processing)
            Container(
              color: Colors.black54,
              child: const Center(child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: Colors.white),
                  SizedBox(height: 16),
                  Text('Processing…', style: TextStyle(color: Colors.white, fontFamily: 'Poppins', fontSize: 14)),
                ],
              )),
            ),
        ],
      ),
    );
  }
}

class _TransferConfirmDialog extends StatelessWidget {
  final Map<String, dynamic> snapshot;
  const _TransferConfirmDialog({required this.snapshot});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text('Accept Vehicle?', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(10)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _InfoRow('Make/Model', '${snapshot['make'] ?? '—'} ${snapshot['model'] ?? ''}'),
                _InfoRow('Year', snapshot['year']?.toString() ?? '—'),
                _InfoRow('Plate', snapshot['licensePlate'] ?? '—'),
                if (snapshot['color'] != null) _InfoRow('Color', snapshot['color']),
                _InfoRow('From', snapshot['ownerName'] ?? '—'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: AppColors.warningLight, borderRadius: BorderRadius.circular(8)),
            child: const Row(children: [
              Icon(Icons.warning_amber_rounded, size: 16, color: AppColors.warning),
              SizedBox(width: 8),
              Expanded(child: Text('This will permanently transfer ownership to you.', style: TextStyle(fontFamily: 'Poppins', fontSize: 12, color: AppColors.warning))),
            ]),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, true),
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
          child: const Text('Accept Transfer', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(children: [
      SizedBox(width: 80, child: Text(label, style: const TextStyle(fontFamily: 'Poppins', fontSize: 12, color: AppColors.textSecondary))),
      Expanded(child: Text(value, style: const TextStyle(fontFamily: 'Poppins', fontSize: 12, fontWeight: FontWeight.w600))),
    ]),
  );
}

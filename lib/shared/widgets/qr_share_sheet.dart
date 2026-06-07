import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';

/// Shows a bottom sheet with a QR code for sharing or transferring a resource.
/// [token] is the short token from the backend.
/// [type] is one of: vehicle_transfer, vehicle_share, bill_share, harvest_share.
/// [expiresAt] is the token expiry.
/// [title] and [subtitle] are display labels.
Future<void> showQrShareSheet(
  BuildContext context, {
  required String token,
  required String type,
  required DateTime expiresAt,
  required String title,
  String? subtitle,
}) {
  final isTransfer = type == 'vehicle_transfer';
  // The QR value: for transfer it embeds the token for deep-link;
  // for share types it's the public HTML URL.
  final qrValue = isTransfer
      ? '${AppConstants.baseUrl.replaceAll('/api', '')}/qr/claim/$token'
      : '${AppConstants.baseUrl.replaceAll('/api', '')}/api/qr/view/$token/html';

  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => _QrSheet(
      token: token,
      qrValue: qrValue,
      type: type,
      expiresAt: expiresAt,
      title: title,
      subtitle: subtitle,
      isTransfer: isTransfer,
    ),
  );
}

class _QrSheet extends StatelessWidget {
  final String token;
  final String qrValue;
  final String type;
  final DateTime expiresAt;
  final String title;
  final String? subtitle;
  final bool isTransfer;

  const _QrSheet({
    required this.token, required this.qrValue, required this.type,
    required this.expiresAt, required this.title, this.subtitle, required this.isTransfer,
  });

  Color get _accentColor {
    switch (type) {
      case 'vehicle_transfer': return AppColors.error;
      case 'vehicle_share':    return AppColors.vehicleColor;
      case 'bill_share':       return AppColors.billingColor;
      case 'harvest_share':    return AppColors.agriColor;
      default:                 return AppColors.primary;
    }
  }

  String get _typeLabel {
    switch (type) {
      case 'vehicle_transfer': return 'Vehicle Transfer';
      case 'vehicle_share':    return 'Vehicle Share';
      case 'bill_share':       return 'Bill Share';
      case 'harvest_share':    return 'Harvest Share';
      default: return 'Share';
    }
  }

  @override
  Widget build(BuildContext context) {
    final remaining = expiresAt.difference(DateTime.now());
    final remainingLabel = remaining.inMinutes < 60
        ? '${remaining.inMinutes}m remaining'
        : remaining.inHours < 24
            ? '${remaining.inHours}h remaining'
            : '${remaining.inDays}d remaining';

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(width: 36, height: 4, decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 20),

          // Type badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(color: _accentColor.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
            child: Text(_typeLabel, style: TextStyle(fontFamily: 'Poppins', fontSize: 12, fontWeight: FontWeight.w600, color: _accentColor)),
          ),
          const SizedBox(height: 12),

          Text(title, style: AppTextStyles.h3, textAlign: TextAlign.center),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle!, style: AppTextStyles.body2, textAlign: TextAlign.center),
          ],
          const SizedBox(height: 20),

          // QR Code
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: _accentColor.withOpacity(0.12), blurRadius: 20, spreadRadius: 2)],
              border: Border.all(color: _accentColor.withOpacity(0.2), width: 2),
            ),
            child: QrImageView(
              data: qrValue,
              version: QrVersions.auto,
              size: 200,
              eyeStyle: QrEyeStyle(eyeShape: QrEyeShape.square, color: _accentColor),
              dataModuleStyle: QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: AppColors.textPrimary),
            ),
          ),
          const SizedBox(height: 16),

          // Expiry badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: remaining.inMinutes < 30 ? AppColors.errorLight : AppColors.background,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: remaining.inMinutes < 30 ? AppColors.error : AppColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.timer_outlined, size: 14, color: remaining.inMinutes < 30 ? AppColors.error : AppColors.textSecondary),
                const SizedBox(width: 5),
                Text(remainingLabel, style: TextStyle(fontFamily: 'Poppins', fontSize: 12, color: remaining.inMinutes < 30 ? AppColors.error : AppColors.textSecondary, fontWeight: FontWeight.w500)),
              ],
            ),
          ),

          if (isTransfer) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: AppColors.errorLight, borderRadius: BorderRadius.circular(8), border: Border.all(color: AppColors.error.withOpacity(0.3))),
              child: Row(children: [
                const Icon(Icons.warning_amber_rounded, color: AppColors.error, size: 16),
                const SizedBox(width: 8),
                const Expanded(child: Text('Single-use transfer QR. Once scanned, ownership changes permanently.', style: TextStyle(fontFamily: 'Poppins', fontSize: 11.5, color: AppColors.error))),
              ]),
            ),
          ],

          const SizedBox(height: 20),

          // Actions
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: qrValue));
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Link copied!')));
                },
                icon: const Icon(Icons.copy_rounded, size: 16),
                label: const Text('Copy Link', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w500)),
              ),
            ),
            const SizedBox(width: 12),
            if (!isTransfer)
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () async {
                    final uri = Uri.parse(qrValue);
                    if (await canLaunchUrl(uri)) launchUrl(uri, mode: LaunchMode.externalApplication);
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: _accentColor, foregroundColor: Colors.white),
                  icon: const Icon(Icons.open_in_browser_rounded, size: 16),
                  label: const Text('Preview', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w500)),
                ),
              ),
          ]),
        ],
      ),
    );
  }
}

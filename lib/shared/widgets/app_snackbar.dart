import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

enum SnackType { success, error, warning, info }

class AppSnackbar {
  AppSnackbar._();

  // ── Public API ──────────────────────────────────────────────────────────────

  static void success(BuildContext context, String message, {String? action, VoidCallback? onAction}) =>
      _show(context, message, SnackType.success, action: action, onAction: onAction);

  static void error(BuildContext context, String message, {String? action, VoidCallback? onAction}) =>
      _show(context, message, SnackType.error, action: action, onAction: onAction);

  static void warning(BuildContext context, String message, {String? action, VoidCallback? onAction}) =>
      _show(context, message, SnackType.warning, action: action, onAction: onAction);

  static void info(BuildContext context, String message, {String? action, VoidCallback? onAction}) =>
      _show(context, message, SnackType.info, action: action, onAction: onAction);

  // ── Internal ────────────────────────────────────────────────────────────────

  static void _show(
    BuildContext context,
    String message,
    SnackType type, {
    String? action,
    VoidCallback? onAction,
  }) {
    if (!context.mounted) return;

    final (color, bg, icon) = switch (type) {
      SnackType.success => (AppColors.secondary,     AppColors.secondaryLight, Icons.check_circle_rounded),
      SnackType.error   => (AppColors.error,         AppColors.errorLight,     Icons.error_rounded),
      SnackType.warning => (AppColors.warning,       AppColors.warningLight,   Icons.warning_rounded),
      SnackType.info    => (AppColors.primary,       AppColors.primaryLight,   Icons.info_rounded),
    };

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.transparent,
          elevation: 0,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          duration: type == SnackType.error
              ? const Duration(seconds: 5)
              : const Duration(seconds: 3),
          content: _SnackContent(
            message: message,
            color: color,
            bg: bg,
            icon: icon,
            action: action,
            onAction: () {
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
              onAction?.call();
            },
          ),
        ),
      );
  }
}

class _SnackContent extends StatelessWidget {
  final String message;
  final Color color;
  final Color bg;
  final IconData icon;
  final String? action;
  final VoidCallback? onAction;

  const _SnackContent({
    required this.message,
    required this.color,
    required this.bg,
    required this.icon,
    this.action,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.35), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            message,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: color.withOpacity(0.9),
              height: 1.4,
            ),
          ),
        ),
        if (action != null) ...[
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onAction,
            child: Text(
              action!,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ]),
    );
  }
}

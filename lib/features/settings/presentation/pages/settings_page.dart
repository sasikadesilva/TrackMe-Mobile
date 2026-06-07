import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../auth/presentation/bloc/auth_notifier.dart';

// ── Settings Providers ────────────────────────────────────────────────────────
final _settingsBoxProvider = Provider<Box>((ref) => Hive.box(AppConstants.settingsBox));

// Persistent setting: use inventory by default in bill creation
final useInventoryByDefaultProvider = Provider<bool>((ref) {
  final box = ref.watch(_settingsBoxProvider);
  return box.get('useInventoryByDefault', defaultValue: false) as bool;
});

// ── Settings Page ─────────────────────────────────────────────────────────────
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final useInventory = ref.watch(useInventoryByDefaultProvider);
    final box = ref.read(_settingsBoxProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Profile ──────────────────────────────────────────────────────
          _SectionHeader('Profile'),
          _SettingsCard(children: [
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              leading: CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.primaryLight,
                child: Text(
                  user?.name.isNotEmpty == true ? user!.name[0].toUpperCase() : '?',
                  style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 18, color: AppColors.primary),
                ),
              ),
              title: Text(user?.name ?? 'Loading…', style: AppTextStyles.h4),
              subtitle: Text(user?.email ?? '', style: AppTextStyles.caption),
              trailing: TextButton(
                onPressed: () => _showEditProfile(context, ref),
                child: const Text('Edit', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, color: AppColors.primary)),
              ),
            ),
            if (user?.phone != null)
              _InfoTile(icon: Icons.phone_outlined, label: user!.phone!),
          ]),
          const SizedBox(height: 16),

          // ── Billing & Inventory ──────────────────────────────────────────
          _SectionHeader('Billing & Inventory'),
          _SettingsCard(children: [
            _SwitchTile(
              icon: Icons.inventory_2_outlined,
              title: 'Use Inventory by Default',
              subtitle: 'When creating a bill, show the inventory picker automatically',
              value: useInventory,
              onChanged: (v) {
                box.put('useInventoryByDefault', v);
                // Invalidate the provider so the UI rebuilds
                // ignore: unused_result
                ref.invalidate(useInventoryByDefaultProvider);
              },
            ),
            const Divider(height: 1, indent: 54),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 14),
              leading: const Icon(Icons.inventory_2_rounded, color: AppColors.primary, size: 22),
              title: const Text('Manage Inventory', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 13.5, color: AppColors.textPrimary)),
              trailing: const Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.textHint),
              onTap: () => context.push('/inventory'),
            ),
          ]),
          const SizedBox(height: 16),

          // ── Notifications ────────────────────────────────────────────────
          _SectionHeader('Notifications'),
          _SettingsCard(children: [
            _SwitchTile(
              icon: Icons.notifications_outlined,
              title: 'Push Notifications',
              subtitle: 'Reminders, low stock alerts, and document expiry',
              value: box.get('notificationsEnabled', defaultValue: true) as bool,
              onChanged: (v) => box.put('notificationsEnabled', v),
            ),
            const Divider(height: 1, indent: 54),
            _SwitchTile(
              icon: Icons.warning_amber_outlined,
              title: 'Low Stock Alerts',
              subtitle: 'Get notified when inventory items run low',
              value: box.get('lowStockAlerts', defaultValue: true) as bool,
              onChanged: (v) => box.put('lowStockAlerts', v),
            ),
          ]),
          const SizedBox(height: 16),

          // ── App ──────────────────────────────────────────────────────────
          _SectionHeader('App'),
          _SettingsCard(children: [
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 14),
              leading: const Icon(Icons.brightness_6_outlined, color: AppColors.textSecondary, size: 22),
              title: const Text('Theme', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 13.5, color: AppColors.textPrimary)),
              subtitle: const Text('Follows system setting (light/dark)', style: TextStyle(fontFamily: 'Poppins', fontSize: 11.5, color: AppColors.textSecondary)),
              trailing: const Icon(Icons.phone_android_rounded, size: 16, color: AppColors.textHint),
            ),
            const Divider(height: 1, indent: 54),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 14),
              leading: const Icon(Icons.info_outline_rounded, color: AppColors.textSecondary, size: 22),
              title: const Text('Version', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 13.5, color: AppColors.textPrimary)),
              trailing: const Text('1.0.0', style: TextStyle(fontFamily: 'Poppins', fontSize: 13, color: AppColors.textHint)),
            ),
          ]),
          const SizedBox(height: 16),

          // ── Account ──────────────────────────────────────────────────────
          _SectionHeader('Account'),
          _SettingsCard(children: [
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 14),
              leading: const Icon(Icons.logout_rounded, color: AppColors.error, size: 22),
              title: const Text('Sign Out', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 13.5, color: AppColors.error)),
              onTap: () => _confirmLogout(context, ref),
            ),
          ]),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Sign Out?', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700)),
        content: const Text('You will need to log in again to access your account.', style: TextStyle(fontFamily: 'Poppins')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white),
            child: const Text('Sign Out', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(authNotifierProvider.notifier).logout();
    }
  }

  Future<void> _showEditProfile(BuildContext context, WidgetRef ref) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => const _EditProfileSheet(),
    );
  }
}

// ── Edit Profile Sheet ────────────────────────────────────────────────────────
class _EditProfileSheet extends ConsumerStatefulWidget {
  const _EditProfileSheet();
  @override
  ConsumerState<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends ConsumerState<_EditProfileSheet> {
  final _nameCtrl      = TextEditingController();
  final _phoneCtrl     = TextEditingController();
  final _businessCtrl  = TextEditingController();
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(currentUserProvider);
    _nameCtrl.text     = user?.name ?? '';
    _phoneCtrl.text    = user?.phone ?? '';
    _businessCtrl.text = Hive.box(AppConstants.settingsBox).get('businessName', defaultValue: '') as String;
  }

  @override
  void dispose() {
    _nameCtrl.dispose(); _phoneCtrl.dispose(); _businessCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _loading = true);
    try {
      // Save business name to local settings box
      Hive.box(AppConstants.settingsBox).put('businessName', _businessCtrl.text.trim());
      // Update profile on backend via auth repository
      await ref.read(authNotifierProvider.notifier).updateProfile(
        name: _nameCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
      );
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
          Text('Edit Profile', style: AppTextStyles.h3),
          const Spacer(),
          IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
        ]),
        const SizedBox(height: 16),
        AppTextField(controller: _nameCtrl, label: 'Full Name', hint: 'Your name', prefixIcon: Icons.person_outline),
        const SizedBox(height: 12),
        AppTextField(controller: _phoneCtrl, label: 'Phone Number', hint: '077 xxx xxxx', keyboardType: TextInputType.phone, prefixIcon: Icons.phone_outlined),
        const SizedBox(height: 12),
        AppTextField(controller: _businessCtrl, label: 'Business Name (optional)', hint: 'Shop / Restaurant name', prefixIcon: Icons.storefront_outlined),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _loading ? null : _save,
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: _loading
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Text('Save Changes', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 15)),
          ),
        ),
      ]),
    );
  }
}

// ── Reusable Settings UI Pieces ───────────────────────────────────────────────
class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 8),
    child: Text(title.toUpperCase(),
        style: const TextStyle(fontFamily: 'Poppins', fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.8, color: AppColors.textHint)),
  );
}

class _SettingsCard extends StatelessWidget {
  final List<Widget> children;
  const _SettingsCard({required this.children});
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(color: AppColors.cardBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
    child: Column(children: children),
  );
}

class _SwitchTile extends StatefulWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _SwitchTile({required this.icon, required this.title, required this.subtitle, required this.value, required this.onChanged});
  @override
  State<_SwitchTile> createState() => _SwitchTileState();
}

class _SwitchTileState extends State<_SwitchTile> {
  late bool _val;
  @override
  void initState() { super.initState(); _val = widget.value; }
  @override
  Widget build(BuildContext context) => SwitchListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 14),
    secondary: Icon(widget.icon, color: AppColors.textSecondary, size: 22),
    title: Text(widget.title, style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 13.5, color: AppColors.textPrimary)),
    subtitle: Text(widget.subtitle, style: const TextStyle(fontFamily: 'Poppins', fontSize: 11.5, color: AppColors.textSecondary)),
    value: _val,
    onChanged: (v) { setState(() => _val = v); widget.onChanged(v); },
    activeColor: AppColors.primary,
  );
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  const _InfoTile({required this.icon, required this.label});
  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 14),
    leading: Icon(icon, color: AppColors.textSecondary, size: 20),
    title: Text(label, style: const TextStyle(fontFamily: 'Poppins', fontSize: 13, color: AppColors.textSecondary)),
    dense: true,
  );
}

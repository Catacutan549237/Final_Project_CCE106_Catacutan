import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../shared/widgets/app_theme.dart';
import '../shared/providers/auth_provider.dart';
import '../shared/providers/theme_provider.dart';

// Settings / More
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final employee = auth.employee;

    return Scaffold(
      backgroundColor: AppColors.bgSubtle,
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            title: const Text('More'),
            backgroundColor: AppColors.bgSubtle,
            floating: true,
            snap: true,
          ),
        ],
        body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // User card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.bg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.primaryGreen,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      employee?.name.isNotEmpty == true
                          ? employee!.name[0].toUpperCase()
                          : '?',
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        employee?.name ?? '',
                        style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary),
                      ),
                      Text(
                        employee?.email ?? '',
                        style: GoogleFonts.inter(
                            fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: auth.isManager
                        ? AppColors.primaryGreen.withValues(alpha: 0.12)
                        : AppColors.accentYellow.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    auth.isManager ? 'Manager' : 'Cashier',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: auth.isManager
                          ? AppColors.primaryGreen
                          : const Color(0xFF8B6914),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          // Settings tiles
          _SectionHeader('Operations'),
          _SettingsTile(
            icon: Icons.account_balance_wallet_rounded,
            label: 'Cash Sessions',
            subtitle: 'Shift history & startup cash',
            onTap: () => context.go('/more/cash-sessions'),
          ),
          const SizedBox(height: 16),
          _SectionHeader('Catalog'),
          if (auth.isManager) ...[
            _SettingsTile(
              icon: Icons.fastfood_rounded,
              label: 'Manage Products',
              subtitle: 'Add or edit menu items',
              onTap: () => context.go('/more/products'),
            ),
            _SettingsTile(
              icon: Icons.kitchen_rounded,
              label: 'Manage Ingredients',
              subtitle: 'Add or edit raw ingredients',
              onTap: () => context.go('/more/ingredients'),
            ),
          ],
          const SizedBox(height: 16),
          _SectionHeader('Appearance'),
          _SettingsTile(
            icon: Icons.palette_rounded,
            label: 'App Theme',
            subtitle: 'Change colors and dark mode',
            onTap: () => _showThemePicker(context),
          ),
          const SizedBox(height: 16),
          _SectionHeader('Administration'),
          if (auth.isManager)
            _SettingsTile(
              icon: Icons.people_rounded,
              label: 'Employees',
              subtitle: 'Manage staff accounts',
              onTap: () => context.go('/more/employees'),
            ),
          _SettingsTile(
            icon: Icons.notifications_rounded,
            label: 'Notifications',
            subtitle: 'Low stock alerts',
            onTap: () => context.go('/more/notifications'),
          ),
          _SettingsTile(
            icon: Icons.security_rounded,
            label: 'Security',
            subtitle: 'Approval history & sessions',
            onTap: () => context.go('/more/security'),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            icon: Icon(Icons.logout_rounded,
                size: 18, color: AppColors.statusLow),
            label: Text('Sign Out',
                style: TextStyle(color: AppColors.statusLow)),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: AppColors.statusLow.withValues(alpha: 0.5)),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: () async {
              await auth.signOut();
              if (context.mounted) context.go('/sign-in');
            },
          ),
          const SizedBox(height: 32),
        ],
      ),
      ),
    );
  }

  void _showThemePicker(BuildContext context) {
    final themeProv = context.read<ThemeProvider>();
    
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Select Theme',
                  style: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                _ThemeOptionTile(
                  title: 'Light (Default)',
                  value: AppThemeStyle.light,
                  groupValue: themeProv.currentTheme,
                  onChanged: (val) {
                    themeProv.setTheme(val!);
                    Navigator.pop(ctx);
                  },
                ),
                _ThemeOptionTile(
                  title: 'Dark Mode',
                  value: AppThemeStyle.dark,
                  groupValue: themeProv.currentTheme,
                  onChanged: (val) {
                    themeProv.setTheme(val!);
                    Navigator.pop(ctx);
                  },
                ),
                _ThemeOptionTile(
                  title: 'Green',
                  value: AppThemeStyle.green,
                  groupValue: themeProv.currentTheme,
                  onChanged: (val) {
                    themeProv.setTheme(val!);
                    Navigator.pop(ctx);
                  },
                ),
                _ThemeOptionTile(
                  title: 'Yellow',
                  value: AppThemeStyle.yellow,
                  groupValue: themeProv.currentTheme,
                  onChanged: (val) {
                    themeProv.setTheme(val!);
                    Navigator.pop(ctx);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ThemeOptionTile extends StatelessWidget {
  final String title;
  final AppThemeStyle value;
  final AppThemeStyle groupValue;
  final ValueChanged<AppThemeStyle?> onChanged;

  const _ThemeOptionTile({
    required this.title,
    required this.value,
    required this.groupValue,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return RadioListTile<AppThemeStyle>(
      title: Text(
        title,
        style: GoogleFonts.inter(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w500,
        ),
      ),
      value: value,
      groupValue: groupValue,
      onChanged: onChanged,
      activeColor: AppColors.primaryGreen,
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title.toUpperCase(),
        style: GoogleFonts.inter(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final Color? iconColor;
  final VoidCallback onTap;

  const _SettingsTile({
    required this.icon,
    required this.label,
    this.subtitle,
    this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color:
                (iconColor ?? AppColors.primaryGreen).withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon,
              size: 20,
              color: iconColor ?? AppColors.primaryGreen),
        ),
        title: Text(label,
            style:
                GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14)),
        subtitle: subtitle != null
            ? Text(subtitle!,
                style: GoogleFonts.inter(
                    fontSize: 12, color: AppColors.textSecondary))
            : null,
        trailing: Icon(Icons.chevron_right_rounded,
            color: AppColors.textSecondary),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../shared/widgets/app_theme.dart';
import '../shared/widgets/alerts.dart';
import '../shared/providers/auth_provider.dart';
import '../shared/services/auth_service.dart';
import '../shared/services/firestore_service.dart';
import '../shared/models/employee.dart';

// Employees
class EmployeesPage extends StatefulWidget {
  const EmployeesPage({super.key});

  @override
  State<EmployeesPage> createState() => _EmployeesPageState();
}

class _EmployeesPageState extends State<EmployeesPage> {
  bool _showFab = true;
  bool _showArchived = false;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final fs = FirestoreService();

    return Scaffold(
      backgroundColor: AppColors.bgSubtle,
      appBar: AppBar(
        title: Text(_showArchived ? 'Inactive Employees' : 'Employees'),
        actions: [
          IconButton(
            icon: Icon(_showArchived ? Icons.people_rounded : Icons.archive_rounded),
            tooltip: _showArchived ? 'View Active' : 'View Inactive',
            onPressed: () => setState(() => _showArchived = !_showArchived),
          ),
        ],
      ),
      body: NotificationListener<UserScrollNotification>(
        onNotification: (notification) {
          if (notification.direction == ScrollDirection.forward) {
            if (!_showFab) setState(() => _showFab = true);
          } else if (notification.direction == ScrollDirection.reverse) {
            if (_showFab) setState(() => _showFab = false);
          }
          return false;
        },
        child: StreamBuilder<List<Employee>>(
          stream: fs.streamEmployees(activeOnly: !_showArchived),
        builder: (ctx, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final employees = snap.data ?? [];
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: employees.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (ctx, i) => _EmployeeTile(
              employee: employees[i],
              canEdit: auth.isManager,
              fs: fs,
            ),
          );
        },
      ),
      ),
      floatingActionButton: (auth.isManager && !_showArchived)
          ? AnimatedPadding(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.only(bottom: _showFab ? 76.0 : 0.0),
              child: FloatingActionButton.extended(
                onPressed: () => _showAddEmployeeDialog(context),
                backgroundColor: AppColors.primaryGreen,
                icon: const Icon(Icons.person_add_rounded, color: Colors.white),
                label: Text('Add Employee',
                  style: GoogleFonts.inter(
                      color: Colors.white, fontWeight: FontWeight.w600)),
              ),
            )
          : null,
    );
  }

  void _showAddEmployeeDialog(BuildContext context) {
    final emailCtrl = TextEditingController();
    String role = 'cashier';

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.bg,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          title: const Text('Add Employee'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email')),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                dropdownColor: AppColors.bg,
                initialValue: role,
                decoration: const InputDecoration(labelText: 'Role'),
                items: ['cashier', 'manager']
                    .map((r) =>
                        DropdownMenuItem(value: r, child: Text(r)))
                    .toList(),
                onChanged: (v) =>
                    setDialogState(() => role = v ?? 'cashier'),
              ),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final authSvc = AuthService();
                try {
                  await authSvc.preRegisterEmployee(
                    email: emailCtrl.text.trim(),
                    name: '',
                    role: role,
                  );
                  if (ctx.mounted) {
                    AppAlerts.showSuccess(ctx, 'Employee invited successfully.');
                    Navigator.pop(ctx);
                  }
                } catch (e) {
                  if (ctx.mounted) {
                    AppAlerts.showError(ctx, 'Invitation failed: $e');
                  }
                }
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmployeeTile extends StatelessWidget {
  final Employee employee;
  final bool canEdit;
  final FirestoreService fs;

  const _EmployeeTile({
    required this.employee,
    required this.canEdit,
    required this.fs,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: employee.isManager
              ? AppColors.primaryGreen.withValues(alpha: 0.15)
              : AppColors.accentYellow.withValues(alpha: 0.2),
          child: Text(
            employee.name.isNotEmpty
                ? employee.name[0].toUpperCase()
                : '?',
            style: GoogleFonts.inter(
              color: employee.isManager
                  ? AppColors.primaryGreen
                  : const Color(0xFF8B6914),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(employee.name,
                    style: GoogleFonts.inter(
                        fontWeight: FontWeight.w600, fontSize: 14)),
                Text(employee.email,
                    style: GoogleFonts.inter(
                        fontSize: 11, color: AppColors.textSecondary)),
              ]),
        ),
        Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: employee.isManager
                ? AppColors.primaryGreen.withValues(alpha: 0.12)
                : AppColors.accentYellow.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            employee.role,
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: employee.isManager
                  ? AppColors.primaryGreen
                  : const Color(0xFF8B6914),
            ),
          ),
        ),
        if (canEdit) ...[
          const SizedBox(width: 8),
          Switch.adaptive(
            value: employee.active,
            activeThumbColor: AppColors.primaryGreen,
            activeTrackColor: AppColors.primaryGreen.withValues(alpha: 0.4),
            onChanged: (v) async {
              if (!v) {
                final confirm = await AppAlerts.showConfirmDialog(
                  context: context,
                  title: 'Deactivate Employee',
                  content: 'Are you sure you want to deactivate ${employee.name}? They will no longer be able to log in.',
                );
                if (!confirm) return;
              } else {
                final confirm = await AppAlerts.showConfirmDialog(
                  context: context,
                  title: 'Reactivate Employee',
                  content: 'Are you sure you want to reactivate ${employee.name}? They will regain access to the system.',
                );
                if (!confirm) return;
              }
              fs.updateEmployee(employee.uid, {'active': v});
            },
          ),
        ],
      ]),
    );
  }
}

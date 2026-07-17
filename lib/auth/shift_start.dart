import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../shared/widgets/app_theme.dart';
import '../shared/providers/auth_provider.dart';
import '../shared/providers/shift_provider.dart';
import '../shared/services/firestore_service.dart';
import '../shared/models/employee.dart';

// Shift Start
class ShiftStartPage extends StatefulWidget {
  const ShiftStartPage({super.key});

  @override
  State<ShiftStartPage> createState() => _ShiftStartPageState();
}

class _ShiftStartPageState extends State<ShiftStartPage> {
  final _fs = FirestoreService();
  List<Employee> _managers = [];
  Employee? _selectedManager;
  double _startupCash = 1000;
  final _customCashCtrl = TextEditingController();
  bool _useCustom = false;
  bool _loadingManagers = true;
  int _step = 0; // 0 = select manager, 1 = startup cash, 2 = confirm

  static const _quickAmounts = [500.0, 1000.0, 1500.0, 2000.0];

  @override
  void initState() {
    super.initState();
    _loadManagers();
  }

  @override
  void dispose() {
    _customCashCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadManagers() async {
    _fs.streamEmployees(role: 'manager').listen((list) {
      if (!mounted) return;
      setState(() {
        _managers = list;
        _loadingManagers = false;
      });
    });
  }

  Future<void> _requestApproval() async {
    if (_selectedManager == null) return;
    final auth = context.read<AuthProvider>();
    final shift = context.read<ShiftProvider>();
    await shift.requestApproval(
      cashierUid: auth.employee!.uid,
      managerUid: _selectedManager!.uid,
    );
  }

  Future<void> _openShift({required bool confirmed}) async {
    final auth = context.read<AuthProvider>();
    final shift = context.read<ShiftProvider>();
    final cash = _useCustom
        ? (double.tryParse(_customCashCtrl.text) ?? 0)
        : _startupCash;
    await shift.openShift(
      cashierUid: auth.employee!.uid,
      startupCash: cash,
      confirmed: confirmed,
    );
    if (!mounted) return;
    context.go('/pos');
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final shiftProv = context.watch<ShiftProvider>();

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Open Shift'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () async {
            await auth.signOut();
            if (context.mounted) context.go('/sign-in');
          },
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: _buildStep(shiftProv, auth),
        ),
      ),
    );
  }

  Widget _buildStep(ShiftProvider shiftProv, AuthProvider auth) {
    switch (shiftProv.approvalState) {
      case ShiftApprovalState.idle:
        return _buildManagerSelection();
      case ShiftApprovalState.requesting:
        return const Center(child: CircularProgressIndicator());
      case ShiftApprovalState.pending:
        return _buildPendingApproval(shiftProv);
      case ShiftApprovalState.approved:
        if (_step < 1) WidgetsBinding.instance.addPostFrameCallback((_) => setState(() => _step = 1));
        return _step == 1 ? _buildStartupCash(shiftProv, auth) : _buildConfirm(shiftProv, auth, confirmed: true);
      case ShiftApprovalState.denied:
        return _buildDenied();
      case ShiftApprovalState.unconfirmed:
        return _buildConfirm(shiftProv, auth, confirmed: false);
    }
  }

  Widget _buildManagerSelection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Request Manager Approval',
            style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 8),
        Text(
          'Select a manager to request shift approval. They will receive a push notification.',
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 28),
        _loadingManagers
            ? const CircularProgressIndicator()
            : _managers.isEmpty
                ? Text('No managers found.',
                    style: TextStyle(color: AppColors.textSecondary))
                : Column(
                    children: _managers
                        .map((m) => _ManagerTile(
                              manager: m,
                              selected: _selectedManager?.uid == m.uid,
                              onTap: () =>
                                  setState(() => _selectedManager = m),
                            ))
                        .toList(),
                  ),
        const SizedBox(height: 28),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            icon: const Icon(Icons.send_rounded, size: 18),
            label: const Text('Request Shift Approval'),
            onPressed: _selectedManager != null ? _requestApproval : null,
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: TextButton(
            onPressed: () => _openShift(confirmed: false),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.textSecondary,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: Text(
              'Open without manager approval',
              style: GoogleFonts.inter(
                fontSize: 13,
                decoration: TextDecoration.underline,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPendingApproval(ShiftProvider shiftProv) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        CircularProgressIndicator(color: AppColors.primaryGreen),
        const SizedBox(height: 24),
        Text(
          'Waiting for approval...',
          style: Theme.of(context).textTheme.titleLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          '${_selectedManager?.name ?? 'Manager'} will receive a push notification.',
          style: TextStyle(color: AppColors.textSecondary),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 40),
        OutlinedButton(
          onPressed: () => _openShift(confirmed: false),
          child: const Text('Open without manager approval'),
        ),
      ],
    );
  }

  Widget _buildDenied() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.statusLow.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.cancel_rounded, color: AppColors.statusLow, size: 48),
        ),
        const SizedBox(height: 20),
        Text('Request Denied', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 8),
        Text('The manager denied the shift request.',
            style: TextStyle(color: AppColors.textSecondary),
            textAlign: TextAlign.center),
        const SizedBox(height: 32),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: () => context.read<ShiftProvider>().reset(),
            child: const Text('Try Again'),
          ),
        ),
      ],
    );
  }

  Widget _buildStartupCash(ShiftProvider shiftProv, AuthProvider auth) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primaryGreen.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.check_circle_rounded,
                color: AppColors.primaryGreen, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Approved by ${_selectedManager?.name ?? 'Manager'}',
              style: GoogleFonts.inter(
                  fontSize: 13,
                  color: AppColors.primaryGreen,
                  fontWeight: FontWeight.w600),
            ),
          ),
        ]),
        const SizedBox(height: 24),
        Text('Startup Cash', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 8),
        Text('How much cash is in the register to start?',
            style: TextStyle(color: AppColors.textSecondary)),
        const SizedBox(height: 24),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _quickAmounts.map((amt) {
            final selected = !_useCustom && _startupCash == amt;
            return ChoiceChip(
              label: Text('₱${amt.toInt()}'),
              selected: selected,
              onSelected: (_) => setState(() {
                _startupCash = amt;
                _useCustom = false;
              }),
              selectedColor: AppColors.primaryGreen,
              labelStyle: GoogleFonts.inter(
                color: selected ? Colors.white : AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _customCashCtrl,
          keyboardType: TextInputType.number,
          onChanged: (v) => setState(() => _useCustom = v.isNotEmpty),
          decoration: InputDecoration(
            labelText: 'Custom amount',
            prefixText: '₱ ',
            prefixIcon: const Icon(Icons.edit_rounded),
          ),
        ),
        const SizedBox(height: 32),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => setState(() => _step = 2),
            child: const Text('Continue'),
          ),
        ),
      ],
    );
  }

  Widget _buildConfirm(ShiftProvider shiftProv, AuthProvider auth,
      {required bool confirmed}) {
    final cash =
        _useCustom ? (double.tryParse(_customCashCtrl.text) ?? 0) : _startupCash;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Ready to Sell', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.bgSubtle,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            children: [
              _SummaryRow('Cashier', auth.employee?.name ?? ''),
              const SizedBox(height: 12),
              _SummaryRow(
                'Authorized by',
                confirmed
                    ? (_selectedManager?.name ?? 'Manager')
                    : 'Unconfirmed',
                valueColor: confirmed ? AppColors.primaryGreen : AppColors.statusLow,
              ),
              const SizedBox(height: 12),
              _SummaryRow('Startup Cash', '₱${cash.toStringAsFixed(2)}'),
              if (!confirmed) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.statusLow.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(children: [
                    Icon(Icons.warning_amber_rounded,
                        color: AppColors.statusLow, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'This shift will be flagged for manager review.',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: AppColors.statusLow,
                        ),
                      ),
                    ),
                  ]),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 28),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            icon: const Icon(Icons.storefront_rounded, size: 18),
            label: const Text('Open Shift & Start Selling'),
            onPressed: () => _openShift(confirmed: confirmed),
          ),
        ),
      ],
    );
  }
}

class _ManagerTile extends StatelessWidget {
  final Employee manager;
  final bool selected;
  final VoidCallback onTap;

  const _ManagerTile({
    required this.manager,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryGreen.withValues(alpha: 0.08) : AppColors.bg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primaryGreen : AppColors.cardBorder,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.primaryGreen.withValues(alpha: 0.15),
            child: Text(
              manager.name.isNotEmpty ? manager.name[0].toUpperCase() : '?',
              style: GoogleFonts.inter(
                color: AppColors.primaryGreen,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(manager.name,
                  style: GoogleFonts.inter(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary)),
              Text(manager.email,
                  style: GoogleFonts.inter(
                      fontSize: 12, color: AppColors.textSecondary)),
            ]),
          ),
          if (selected)
            Icon(Icons.check_circle_rounded, color: AppColors.primaryGreen),
        ]),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _SummaryRow(this.label, this.value, {this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: GoogleFonts.inter(
                fontSize: 13, color: AppColors.textSecondary)),
        Text(value,
            style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: valueColor ?? AppColors.textPrimary)),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../shared/widgets/app_theme.dart';
import '../shared/providers/auth_provider.dart';
import '../shared/providers/shift_provider.dart';
import '../shared/services/firestore_service.dart';
import '../shared/models/transaction.dart';

// End of Day
class EndOfDayPage extends StatelessWidget {
  const EndOfDayPage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final shiftProv = context.watch<ShiftProvider>();
    final shift = shiftProv.currentShift;
    final fs = FirestoreService();

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: const Text('End of Day')),
      body: StreamBuilder<List<Transaction_>>(
        stream: fs.streamTodayTransactions(),
        builder: (ctx, snap) {
          final txns = snap.data ?? [];
          final revenue = txns.fold<double>(0, (s, t) => s + t.totalAmount);
          final cashRevenue = txns
              .where((t) => t.paymentMethod == 'cash')
              .fold<double>(0, (s, t) => s + t.totalAmount);
          final gcashRevenue = txns
              .where((t) => t.paymentMethod == 'gcash')
              .fold<double>(0, (s, t) => s + t.totalAmount);
          final mayaRevenue = txns
              .where((t) => t.paymentMethod == 'maya')
              .fold<double>(0, (s, t) => s + t.totalAmount);
          final expectedCash = (shift?.startupCash ?? 0) + cashRevenue;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Shift Summary',
                    style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 4),
                Text(
                  DateFormat('MMMM d, yyyy').format(DateTime.now()),
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 24),
                // Shift info
                _SummaryCard(children: [
                  _Row('Cashier', auth.employee?.name ?? '—'),
                  _Row('Shift ID', shift?.id.substring(0, 8) ?? '—'),
                  _Row(
                    'Opened At',
                    shift != null
                        ? DateFormat('hh:mm a').format(shift.openedAt)
                        : '—',
                  ),
                  _Row('Startup Cash',
                      '₱${(shift?.startupCash ?? 0).toStringAsFixed(2)}'),
                  if (shift?.isUnconfirmed == true)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.statusLow.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(children: [
                          Icon(Icons.warning_amber_rounded,
                              color: AppColors.statusLow, size: 16),
                          const SizedBox(width: 6),
                          Text(
                            'Shift opened without manager approval',
                            style: GoogleFonts.inter(
                                fontSize: 11, color: AppColors.statusLow),
                          ),
                        ]),
                      ),
                    ),
                ]),
                const SizedBox(height: 16),
                // Revenue breakdown
                _SummaryCard(children: [
                  _Row('Total Revenue',
                      '₱${revenue.toStringAsFixed(2)}',
                      valueStyle: GoogleFonts.inter(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryGreen)),
                  _Row('Transactions', '${txns.length}'),
                  Divider(color: AppColors.cardBorder),
                  _Row('Cash', '₱${cashRevenue.toStringAsFixed(2)}'),
                  _Row('GCash', '₱${gcashRevenue.toStringAsFixed(2)}'),
                  _Row('Maya', '₱${mayaRevenue.toStringAsFixed(2)}'),
                ]),
                const SizedBox(height: 16),
                // Cash reconciliation
                _SummaryCard(children: [
                  Text('Cash Reconciliation',
                      style: GoogleFonts.inter(
                          fontWeight: FontWeight.w600, fontSize: 14)),
                  const SizedBox(height: 12),
                  _Row('Startup Cash',
                      '₱${(shift?.startupCash ?? 0).toStringAsFixed(2)}'),
                  _Row('+ Cash Sales', '₱${cashRevenue.toStringAsFixed(2)}'),
                  Divider(height: 16, color: AppColors.cardBorder),
                  _Row('Expected in Drawer',
                      '₱${expectedCash.toStringAsFixed(2)}',
                      valueStyle: GoogleFonts.inter(
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryGreen,
                          fontSize: 15)),
                ]),
                const SizedBox(height: 32),
                if (shift != null && shift.isOpen)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.lock_rounded, size: 18),
                      label: const Text('Close Shift'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.statusLow,
                      ),
                      onPressed: () async {
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (_) => AlertDialog(
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20)),
                            title: const Text('Close Shift?'),
                            content: const Text(
                                'This will end the current shift. Are you sure?'),
                            actions: [
                              TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: const Text('Cancel')),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.statusLow),
                                onPressed: () =>
                                    Navigator.pop(context, true),
                                child: const Text('Close Shift'),
                              ),
                            ],
                          ),
                        );
                        if (confirmed == true && context.mounted) {
                          await shiftProv.closeCurrentShift();
                          if (context.mounted) context.go('/dashboard');
                        }
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final List<Widget> children;
  const _SummaryCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 6,
              offset: const Offset(0, 2))
        ],
      ),
      child: Column(children: children),
    );
  }
}

class _Row extends StatelessWidget {
  final String label, value;
  final TextStyle? valueStyle;

  const _Row(this.label, this.value, {this.valueStyle});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: GoogleFonts.inter(
                  fontSize: 13, color: AppColors.textSecondary)),
          Text(value,
              style: valueStyle ??
                  GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary)),
        ],
      ),
    );
  }
}

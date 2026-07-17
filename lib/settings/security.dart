import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../shared/widgets/app_theme.dart';
import '../shared/providers/auth_provider.dart';
import '../shared/services/firestore_service.dart';
import '../shared/models/shift_request.dart';
import '../shared/models/shift.dart';

// Security
class SecurityPage extends StatelessWidget {
  const SecurityPage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final fs = FirestoreService();

    return Scaffold(
      backgroundColor: AppColors.bgSubtle,
      appBar: AppBar(title: const Text('Security')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Approval History',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          if (auth.isManager)
            StreamBuilder<List<ShiftRequest>>(
              stream: fs.streamApprovalHistory(auth.employee?.uid ?? ''),
              builder: (ctx, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(
                      child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(),
                  ));
                }
                final requests = snap.data ?? [];
                if (requests.isEmpty) {
                  return Text('No approval history yet.',
                      style: TextStyle(color: AppColors.textSecondary));
                }
                return Column(
                  children: requests
                      .map((r) => _ApprovalCard(request: r, fs: fs))
                      .toList(),
                );
              },
            )
          else
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Text(
                'Approval history is visible to managers only.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
          const SizedBox(height: 24),
          Text('Active Sessions',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          StreamBuilder<List<Shift>>(
            stream: fs.streamAllShifts(),
            builder: (ctx, snap) {
              final shifts =
                  (snap.data ?? []).where((s) => s.isOpen).toList();
              if (shifts.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.bg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Text('No active sessions.',
                      style: TextStyle(color: AppColors.textSecondary)),
                );
              }
              return Column(
                children: shifts.map((s) => _SessionCard(shift: s)).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ApprovalCard extends StatelessWidget {
  final ShiftRequest request;
  final FirestoreService fs;

  const _ApprovalCard({required this.request, required this.fs});

  @override
  Widget build(BuildContext context) {
    final statusColor = request.status == 'approved'
        ? AppColors.primaryGreen
        : request.status == 'denied'
            ? AppColors.statusLow
            : AppColors.accentYellow;

    return FutureBuilder(
      future: fs.getEmployee(request.cashierUid),
      builder: (ctx, snap) {
        final cashier = snap.data;
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.bg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Row(children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(cashier?.name ?? request.cashierUid,
                        style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                    Text(
                      DateFormat('MMM d · hh:mm a')
                          .format(request.requestedAt),
                      style: GoogleFonts.inter(
                          fontSize: 11, color: AppColors.textSecondary),
                    ),
                  ]),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                request.status.toUpperCase(),
                style: GoogleFonts.inter(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                    letterSpacing: 0.5),
              ),
            ),
          ]),
        );
      },
    );
  }
}

class _SessionCard extends StatelessWidget {
  final Shift shift;
  const _SessionCard({required this.shift});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: shift.isUnconfirmed
              ? AppColors.statusLow.withValues(alpha: 0.4)
              : AppColors.cardBorder,
        ),
      ),
      child: Row(children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: shift.isUnconfirmed
                ? AppColors.statusLow
                : AppColors.primaryGreen,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'Shift opened ${DateFormat('hh:mm a').format(shift.openedAt)}',
            style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500),
          ),
        ),
        Text(
          '₱${shift.startupCash.toStringAsFixed(0)}',
          style: GoogleFonts.inter(
              fontSize: 12, color: AppColors.textSecondary),
        ),
      ]),
    );
  }
}

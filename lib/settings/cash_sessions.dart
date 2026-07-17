import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../shared/widgets/app_theme.dart';
import '../shared/services/firestore_service.dart';
import '../shared/providers/auth_provider.dart';
import '../shared/models/shift.dart';

// Cash Sessions
class CashSessionsPage extends StatelessWidget {
  const CashSessionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final fs = FirestoreService();
    return Scaffold(
      backgroundColor: AppColors.bgSubtle,
      appBar: AppBar(title: const Text('Cash Sessions')),
      body: StreamBuilder<List<Shift>>(
        stream: fs.streamAllShifts(),
        builder: (ctx, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final shifts = snap.data ?? [];
          if (shifts.isEmpty) {
            return Center(
                child: Text('No sessions yet.',
                    style: TextStyle(color: AppColors.textSecondary)));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: shifts.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (ctx, i) => _ShiftCard(shift: shifts[i]),
          );
        },
      ),
    );
  }
}

class _ShiftCard extends StatelessWidget {
  final Shift shift;
  const _ShiftCard({required this.shift});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isUnconfirmed = shift.isUnconfirmed;
    final isClosed = shift.status == 'closed';
    final statusColor = isUnconfirmed
        ? AppColors.statusLow
        : isClosed
            ? AppColors.textSecondary
            : AppColors.primaryGreen;
    final statusLabel = isUnconfirmed
        ? 'Unconfirmed'
        : isClosed
            ? 'Closed'
            : 'Open';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isUnconfirmed
              ? AppColors.statusLow.withValues(alpha: 0.4)
              : AppColors.cardBorder,
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              DateFormat('MMM d, yyyy · hh:mm a').format(shift.openedAt),
              style: GoogleFonts.inter(
                  fontWeight: FontWeight.w600, fontSize: 13),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                statusLabel,
                style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: statusColor),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Text('Startup: ₱${shift.startupCash.toStringAsFixed(2)}',
                style: GoogleFonts.inter(
                    fontSize: 12, color: AppColors.textSecondary)),
            if (shift.closedAt != null) ...[
              Divider(color: AppColors.cardBorder),
              Text(
                'Closed: ${DateFormat('hh:mm a').format(shift.closedAt!)}',
                style: GoogleFonts.inter(
                    fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
          ],
        ),
        if (isUnconfirmed)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(children: [
              Icon(Icons.warning_amber_rounded,
                  color: AppColors.statusLow, size: 14),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  'Opened without manager approval. Pending review.',
                  style: GoogleFonts.inter(
                      fontSize: 11, color: AppColors.statusLow),
                ),
              ),
              if (auth.isManager)
                TextButton(
                  onPressed: () => FirestoreService().approveShift(shift.id),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primaryGreen,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('Approve'),
                ),
            ]),
          ),
      ]),
    );
  }
}

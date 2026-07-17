import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../shared/widgets/app_theme.dart';

// Payment Confirmation
class PaymentConfirmationSheet extends StatefulWidget {
  final double total;
  final String paymentMethod;

  const PaymentConfirmationSheet({
    super.key,
    required this.total,
    required this.paymentMethod,
  });

  @override
  State<PaymentConfirmationSheet> createState() =>
      _PaymentConfirmationSheetState();
}

class _PaymentConfirmationSheetState extends State<PaymentConfirmationSheet> {
  final _cashReceivedCtrl = TextEditingController();

  double get _change {
    final received = double.tryParse(_cashReceivedCtrl.text) ?? 0;
    return received - widget.total;
  }

  bool get _isCash => widget.paymentMethod == 'cash';

  @override
  void dispose() {
    _cashReceivedCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        left: 24,
        right: 24,
        top: 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.primaryGreen.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.check_circle_rounded,
                  color: AppColors.primaryGreen, size: 48),
            ),
            const SizedBox(height: 16),
            Text('Sale Complete!',
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text(
              _methodLabel(),
              style: GoogleFonts.inter(
                  fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.bgSubtle,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Total Charged',
                      style: TextStyle(color: AppColors.textSecondary)),
                  Text(
                    '₱${widget.total.toStringAsFixed(2)}',
                    style: GoogleFonts.inter(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryGreen,
                    ),
                  ),
                ],
              ),
            ),
            if (_isCash) ...[
              const SizedBox(height: 16),
              TextField(
                controller: _cashReceivedCtrl,
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Cash received',
                  prefixText: '₱ ',
                  prefixIcon: Icon(Icons.payments_rounded),
                ),
              ),
              if (_cashReceivedCtrl.text.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _change >= 0
                        ? AppColors.primaryGreen.withValues(alpha: 0.08)
                        : AppColors.statusLow.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Change',
                          style: TextStyle(
                              color: _change >= 0
                                  ? AppColors.primaryGreen
                                  : AppColors.statusLow,
                              fontWeight: FontWeight.w600)),
                      Text(
                        '₱${_change.toStringAsFixed(2)}',
                        style: GoogleFonts.inter(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: _change >= 0
                                ? AppColors.primaryGreen
                                : AppColors.statusLow),
                      ),
                    ],
                  ),
                ),
              ],
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Done'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _methodLabel() {
    switch (widget.paymentMethod) {
      case 'gcash':
        return 'Paid via GCash';
      case 'maya':
        return 'Paid via Maya';
      default:
        return 'Paid via Cash';
    }
  }
}

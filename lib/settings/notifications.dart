import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../shared/widgets/app_theme.dart';
import '../shared/providers/stock_provider.dart';

// Notifications
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final stock = context.watch<StockProvider>();

    final lowRaw = stock.rawIngredients.where((i) => i.isLow).toList();
    final lowFinished = stock.finishedStock.where((f) => f.isLow).toList();

    return Scaffold(
      backgroundColor: AppColors.bgSubtle,
      appBar: AppBar(title: const Text('Notifications')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Low Stock Alerts',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          if (lowRaw.isEmpty && lowFinished.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Row(children: [
                Icon(Icons.check_circle_rounded,
                    color: AppColors.primaryGreen, size: 20),
                const SizedBox(width: 12),
                Text('All stock levels are healthy!',
                    style: TextStyle(color: AppColors.textSecondary)),
              ]),
            )
          else ...[
            ...lowRaw.map((i) => _AlertCard(
                  name: i.name,
                  detail:
                      '${i.currentStock.toStringAsFixed(1)} ${i.unit} remaining (threshold: ${i.lowStockThreshold.toStringAsFixed(0)})',
                  type: 'RAW',
                  color: AppColors.rawInTag,
                )),
            ...lowFinished.map((f) {
              final product = stock.productById(f.productId);
              return _AlertCard(
                name: product?.name ?? f.productId,
                detail:
                    '${f.currentQty.toStringAsFixed(1)} ${product?.unit ?? 'pcs'} remaining',
                type: 'FINISHED',
                color: AppColors.statusLow,
              );
            }),
          ],
          const SizedBox(height: 24),
          Text('Threshold Settings',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          Text(
            'Tap any ingredient in Stock Monitor to edit its low-stock threshold.',
            style: GoogleFonts.inter(
                fontSize: 13, color: AppColors.textSecondary, height: 1.5),
          ),
        ],
      ),
    );
  }
}

class _AlertCard extends StatelessWidget {
  final String name, detail, type;
  final Color color;

  const _AlertCard({
    required this.name,
    required this.detail,
    required this.type,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(Icons.warning_amber_rounded, color: color, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name,
                style: GoogleFonts.inter(
                    fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
            const SizedBox(height: 2),
            Text(detail,
                style:
                    GoogleFonts.inter(fontSize: 11, color: AppColors.textSecondary)),
          ]),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(type,
              style: GoogleFonts.inter(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: color,
                  letterSpacing: 0.5)),
        ),
      ]),
    );
  }
}

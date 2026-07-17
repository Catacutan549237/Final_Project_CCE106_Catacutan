import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../shared/widgets/app_theme.dart';
import '../shared/widgets/stat_card.dart';
import '../shared/providers/stock_provider.dart';
import '../shared/services/firestore_service.dart';
import '../shared/models/transaction.dart';
import '../shared/models/transaction_item.dart';
import '../shared/models/stock_ledger_entry.dart';

// Reports
class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  DateTime _selectedDate = DateTime.now();
  final _fs = FirestoreService();

  @override
  Widget build(BuildContext context) {
    final stock = context.watch<StockProvider>();

    return Scaffold(
      backgroundColor: AppColors.bgSubtle,
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            title: const Text('Reports'),
            floating: true,
            snap: true,
            actions: [
              TextButton.icon(
                icon: const Icon(Icons.receipt_long_rounded, size: 16),
                label: const Text('Transactions'),
                onPressed: () => context.go('/reports/transactions'),
              ),
              TextButton.icon(
                icon: const Icon(Icons.nightlight_round, size: 16),
                label: const Text('End of Day'),
                onPressed: () => context.go('/reports/end-of-day'),
              ),
            ],
          ),
        ],
        body: StreamBuilder<List<Transaction_>>(
        stream: _fs.streamTransactionsForDate(_selectedDate),
        builder: (ctx, txSnap) {
          final txns = txSnap.data ?? [];
          final revenue = txns.fold<double>(0, (s, t) => s + t.totalAmount);

          return StreamBuilder<List<StockLedgerEntry>>(
            stream: _fs.streamLedgerForDate(_selectedDate),
            builder: (ctx, ledgerSnap) {
              final ledger = ledgerSnap.data ?? [];
              final rawInMap = <String, double>{};
              for (final e in ledger.where((e) => e.type == 'raw_in')) {
                if (e.ingredientId != null) {
                  rawInMap[e.ingredientId!] = (rawInMap[e.ingredientId!] ?? 0) + e.qtyChange;
                }
              }
              final produced = ledger
                  .where((e) => e.type == 'finished_in')
                  .fold<double>(0, (s, e) => s + e.qtyChange);
              final sold = ledger
                  .where((e) => e.type == 'sale_deduction')
                  .fold<double>(0, (s, e) => s + e.qtyChange.abs());

              return CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(child: _buildDatePicker()),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: StatCard(
                              label: 'Revenue',
                              value: '₱${revenue.toStringAsFixed(0)}',
                              icon: Icons.payments_rounded,
                              iconColor: AppColors.primaryGreen,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: StatCard(
                              label: 'Transactions',
                              value: '${txns.length}',
                              icon: Icons.receipt_long_rounded,
                              iconColor: AppColors.accentYellow,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 20)),
                  SliverToBoxAdapter(
                      child: _buildSalesByProduct(txns, stock)),
                  const SliverToBoxAdapter(child: SizedBox(height: 20)),
                  SliverToBoxAdapter(
                      child: _buildStockFlow(rawInMap, produced, sold, stock)),
                  const SliverToBoxAdapter(child: SizedBox(height: 24)),
                ],
              );
            },
          );
        },
      ),
      ),
    );
  }

  Widget _buildDatePicker() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: GestureDetector(
        onTap: () async {
          final picked = await showDatePicker(
            context: context,
            initialDate: _selectedDate,
            firstDate: DateTime(2024),
            lastDate: DateTime.now(),
          );
          if (picked != null) setState(() => _selectedDate = picked);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.bg,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.calendar_today_rounded,
                  size: 16, color: AppColors.primaryGreen),
              const SizedBox(width: 8),
              Text(
                DateFormat('MMMM d, yyyy').format(_selectedDate),
                style: GoogleFonts.inter(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary),
              ),
              const SizedBox(width: 6),
              Icon(Icons.arrow_drop_down_rounded,
                  color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSalesByProduct(List<Transaction_> txns, StockProvider stock) {
    if (txns.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.bg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Sales by Product', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 16),
              Text('No sales data for this date.',
                  style: TextStyle(color: AppColors.textSecondary)),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: FutureBuilder<List<TransactionItem>>(
          future: _fs.getItemsForTransactions(txns.map((t) => t.id).toList()),
          builder: (ctx, snap) {
            if (!snap.hasData) {
              return const Center(
                  child: Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(strokeWidth: 2),
              ));
            }
            final items = snap.data!;
            // Aggregate qty & revenue per product
            final Map<String, Map<String, dynamic>> productMap = {};
            for (final item in items) {
              if (!productMap.containsKey(item.productId)) {
                productMap[item.productId] = {
                  'name': item.productName,
                  'qty': 0,
                  'revenue': 0.0,
                };
              }
              productMap[item.productId]!['qty'] =
                  (productMap[item.productId]!['qty'] as int) + item.quantity;
              productMap[item.productId]!['revenue'] =
                  (productMap[item.productId]!['revenue'] as double) + item.subtotal;
            }
            final sorted = productMap.entries.toList()
              ..sort((a, b) => (b.value['revenue'] as double)
                  .compareTo(a.value['revenue'] as double));
            final maxRevenue = sorted.isEmpty
                ? 1.0
                : (sorted.first.value['revenue'] as double);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Sales by Product',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 16),
                ...sorted.take(6).map((entry) {
                  final revenue = entry.value['revenue'] as double;
                  final qty = entry.value['qty'] as int;
                  final pct = maxRevenue > 0 ? revenue / maxRevenue : 0.0;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(entry.value['name'] as String,
                                  style: GoogleFonts.inter(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500)),
                            ),
                            Text(
                              '${qty}x · ₱${revenue.toStringAsFixed(0)}',
                              style: GoogleFonts.inter(
                                  fontSize: 12,
                                  color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: pct.clamp(0.0, 1.0),
                            minHeight: 6,
                            backgroundColor: AppColors.cardBorder,
                            valueColor: AlwaysStoppedAnimation(
                                AppColors.primaryGreen),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildStockFlow(Map<String, double> rawInMap, double produced, double sold, StockProvider stock) {
    // Filter to only include main meats (exclude condiments)
    final List<MapEntry<String, double>> filteredRawIn = [];
    for (final entry in rawInMap.entries) {
      final ingName = stock.rawIngredients
          .where((i) => i.id == entry.key)
          .map((i) => i.name)
          .firstWhere((_) => true, orElse: () => 'Unknown');
      
      final lowerName = ingName.toLowerCase();
      if (lowerName.contains('meat') || 
          lowerName.contains('chicken') || 
          lowerName.contains('pork') || 
          lowerName.contains('liempo') || 
          lowerName.contains('beef')) {
        filteredRawIn.add(entry);
      }
    }

    final sortedRawIn = filteredRawIn
      ..sort((a, b) => b.value.compareTo(a.value));
    final topRawIn = sortedRawIn.take(5).toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Stock Flow Today',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 16),
            if (topRawIn.isEmpty)
              _FlowRow(
                label: 'Raw In',
                value: 0,
                color: AppColors.rawInTag,
                tag: 'RAW IN',
              )
            else
              ...topRawIn.map((entry) {
                final ingName = stock.rawIngredients
                    .where((i) => i.id == entry.key)
                    .map((i) => i.name)
                    .firstWhere((_) => true, orElse: () => 'Unknown');
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _FlowRow(
                    label: ingName,
                    value: entry.value,
                    color: AppColors.rawInTag,
                    tag: 'RAW IN',
                  ),
                );
              }),
            const SizedBox(height: 0), // already padded above
            _FlowRow(
              label: 'Produced',
              value: produced,
              color: AppColors.primaryGreen,
              tag: 'PRODUCED',
            ),
            const SizedBox(height: 10),
            _FlowRow(
              label: 'Sold',
              value: sold,
              color: AppColors.accentYellow,
              tag: 'SOLD',
            ),
          ],
        ),
      ),
    );
  }
}

class _FlowRow extends StatelessWidget {
  final String label, tag;
  final double value;
  final Color color;

  const _FlowRow(
      {required this.label,
      required this.value,
      required this.color,
      required this.tag});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(tag,
            style: GoogleFonts.inter(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: color,
                letterSpacing: 0.5)),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Text(label,
            style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary)),
      ),
      Text(
        value.toStringAsFixed(1),
        style: GoogleFonts.inter(
            fontWeight: FontWeight.w700, color: AppColors.textPrimary),
      ),
    ]);
  }
}

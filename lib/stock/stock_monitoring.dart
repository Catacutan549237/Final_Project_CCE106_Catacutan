import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../shared/widgets/app_theme.dart';
import '../shared/widgets/low_stock_badge.dart';
import '../shared/providers/stock_provider.dart';
import '../shared/services/firestore_service.dart';
import '../shared/models/raw_ingredient.dart';
import '../shared/models/finished_stock.dart';

// Stock Monitoring
class StockMonitoringPage extends StatefulWidget {
  const StockMonitoringPage({super.key});

  @override
  State<StockMonitoringPage> createState() => _StockMonitoringPageState();
}

class _StockMonitoringPageState extends State<StockMonitoringPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  final _fs = FirestoreService();
  bool _showFab = true;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stock = context.watch<StockProvider>();

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: NotificationListener<UserScrollNotification>(
        onNotification: (notification) {
          if (notification.direction == ScrollDirection.forward) {
            if (!_showFab) setState(() => _showFab = true);
          } else if (notification.direction == ScrollDirection.reverse) {
            if (_showFab) setState(() => _showFab = false);
          }
          return false;
        },
        child: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            title: const Text('Stock Monitor'),
            floating: true,
            snap: true,
            pinned: true,
            bottom: TabBar(
              controller: _tabCtrl,
              labelColor: AppColors.primaryGreen,
              unselectedLabelColor: AppColors.textSecondary,
              indicatorColor: AppColors.primaryGreen,
              tabs: [
                Tab(
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.grass_rounded, size: 16),
                    const SizedBox(width: 6),
                    const Text('Raw Ingredients'),
                  ]),
                ),
                Tab(
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.inventory_rounded, size: 16),
                    const SizedBox(width: 6),
                    const Text('Finished Products'),
                  ]),
                ),
              ],
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabCtrl,
          children: [
            _RawIngredientsList(ingredients: stock.rawIngredients, fs: _fs),
            _FinishedStockList(
                stocks: stock.finishedStock,
                stockProvider: stock,
                fs: _fs),
          ],
        ),
      ),
    ),
    floatingActionButton: AnimatedPadding(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.only(bottom: _showFab ? 76.0 : 0.0),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              FloatingActionButton(
                heroTag: 'adjust-stock',
                mini: true,
                backgroundColor: Colors.redAccent,
                onPressed: () => context.go('/stock/adjust'),
                child: const Icon(Icons.remove_circle_outline_rounded,
                    color: Colors.white, size: 20),
              ),
              const SizedBox(height: 8),
              FloatingActionButton(
                heroTag: 'raw-in',
                mini: true,
                backgroundColor: AppColors.rawInTag,
                onPressed: () => context.go('/stock/raw-in'),
                child: const Icon(Icons.add_box_rounded,
                    color: Colors.white, size: 20),
              ),
              const SizedBox(height: 8),
              FloatingActionButton.extended(
                heroTag: 'log-finished',
                backgroundColor: AppColors.primaryGreen,
                onPressed: () => context.go('/stock/log-finished'),
                icon: const Icon(Icons.inventory_rounded,
                    color: Colors.white, size: 18),
                label: Text('Log Finished',
                    style: GoogleFonts.inter(
                        color: Colors.white, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
      ),
    );
  }
}

class _RawIngredientsList extends StatelessWidget {
  final List<RawIngredient> ingredients;
  final FirestoreService fs;

  const _RawIngredientsList(
      {required this.ingredients, required this.fs});

  @override
  Widget build(BuildContext context) {
    if (ingredients.isEmpty) {
      return Center(
          child: Text('No ingredients yet.',
              style: TextStyle(color: AppColors.textSecondary)));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: ingredients.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (ctx, i) => _IngredientCard(
        ingredient: ingredients[i],
        fs: fs,
      ),
    );
  }
}

class _IngredientCard extends StatelessWidget {
  final RawIngredient ingredient;
  final FirestoreService fs;

  const _IngredientCard({required this.ingredient, required this.fs});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Text(ingredient.name,
                  style: GoogleFonts.inter(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                      color: AppColors.textPrimary)),
            ),
            LowStockBadge(isLow: ingredient.isLow),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => _showEditThreshold(context),
              child: Icon(Icons.tune_rounded,
                  size: 18, color: AppColors.textSecondary),
            ),
          ]),
          const SizedBox(height: 10),
          Text(
            '${ingredient.currentStock.toStringAsFixed(1)} ${ingredient.unit}',
            style: GoogleFonts.inter(
                fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  void _showEditThreshold(BuildContext context) {
    final threshCtrl = TextEditingController(
        text: ingredient.lowStockThreshold.toStringAsFixed(0));
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Edit Threshold: ${ingredient.name}'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
              controller: threshCtrl,
              keyboardType: TextInputType.number,
              decoration:
                  const InputDecoration(labelText: 'Low Stock Threshold')),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              await fs.updateRawIngredient(ingredient.id, {
                'low_stock_threshold':
                    double.tryParse(threshCtrl.text) ?? ingredient.lowStockThreshold,
              });
              if (dialogCtx.mounted) Navigator.pop(dialogCtx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class _FinishedStockList extends StatelessWidget {
  final List<FinishedStock> stocks;
  final StockProvider stockProvider;
  final FirestoreService fs;

  const _FinishedStockList(
      {required this.stocks, required this.stockProvider, required this.fs});

  @override
  Widget build(BuildContext context) {
    if (stocks.isEmpty) {
      return Center(
          child: Text('No finished stock yet.',
              style: TextStyle(color: AppColors.textSecondary)));
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      itemCount: stocks.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (ctx, i) {
        final f = stocks[i];
        final product = stockProvider.productById(f.productId);
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.bg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(
                  child: Text(
                    product?.name ?? f.productId,
                    style: GoogleFonts.inter(
                        fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                ),
                LowStockBadge(isLow: f.isLow),
              ]),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${f.currentQty.toStringAsFixed(1)} / ${f.maxQty.toStringAsFixed(0)} ${product?.unit ?? 'pcs'}',
                    style: GoogleFonts.inter(
                        fontSize: 12, color: AppColors.textSecondary),
                  ),
                  Text(
                    '${(f.stockPercent * 100).toStringAsFixed(0)}%',
                    style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: f.isLow
                            ? AppColors.statusLow
                            : AppColors.primaryGreen),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: f.stockPercent,
                  minHeight: 8,
                  backgroundColor: AppColors.cardBorder,
                  valueColor: AlwaysStoppedAnimation(
                    f.isLow ? AppColors.statusLow : AppColors.primaryGreen,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

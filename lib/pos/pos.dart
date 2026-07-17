import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/rendering.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../shared/widgets/app_theme.dart';
import '../shared/widgets/product_card.dart';
import '../shared/providers/auth_provider.dart';
import '../shared/providers/shift_provider.dart';
import '../shared/providers/stock_provider.dart';
import '../shared/models/product.dart';
import 'current_order.dart';

// POS Screen
class PosPage extends StatefulWidget {
  const PosPage({super.key});

  @override
  State<PosPage> createState() => _PosPageState();
}

class _PosPageState extends State<PosPage> {
  final Map<String, int> _orderQty = {};
  String _search = '';
  final _searchCtrl = TextEditingController();
  bool _showFab = true;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _addToOrder(Product product) {
    setState(() => _orderQty[product.id] = (_orderQty[product.id] ?? 0) + 1);
  }

  void _clearOrder() => setState(() => _orderQty.clear());

  List<OrderItem> get _orderItems {
    final stock = context.read<StockProvider>();
    return _orderQty.entries.map((e) {
      final product = stock.productById(e.key)!;
      return OrderItem(
        product: product,
        quantity: e.value,
      );
    }).toList();
  }

  double get _orderTotal => _orderItems.fold(
      0, (sum, i) => sum + i.product.price * i.quantity);

  int get _itemCount => _orderQty.values.fold(0, (a, b) => a + b);

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final shiftProv = context.watch<ShiftProvider>();
    final stock = context.watch<StockProvider>();
    final shift = shiftProv.currentShift;

    final filtered = stock.products
        .where((p) =>
            _search.isEmpty ||
            p.name.toLowerCase().contains(_search.toLowerCase()))
        .toList();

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
            title: const Text('Point of Sale'),
            floating: true,
            snap: true,
            actions: [
              if (shift != null)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: TextButton.icon(
                    icon: Icon(Icons.stop_circle_rounded,
                        size: 16, color: AppColors.statusLow),
                    label: Text('End',
                        style: TextStyle(color: AppColors.statusLow)),
                    onPressed: () => context.go('/reports/end-of-day'),
                  ),
                ),
            ],
          ),
        ],
        body: Column(
          children: [
          // Shift status bar
          if (shift != null)
            _ShiftStatusBar(
              shift: shift,
              orderTotal: _orderTotal,
            ),
          // No shift warning
          if (shift == null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.statusLow.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: AppColors.statusLow.withValues(alpha: 0.3)),
              ),
              child: Column(
                children: [
                  Row(children: [
                    Icon(Icons.lock_clock_rounded,
                        color: AppColors.statusLow, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'No open shift. You must open a shift before taking orders.',
                        style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.statusLow),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.statusLow,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      icon: const Icon(Icons.storefront_rounded,
                          size: 18, color: Colors.white),
                      label: Text('Open a Shift',
                          style: GoogleFonts.inter(
                              fontWeight: FontWeight.w600,
                              color: Colors.white)),
                      onPressed: () => context.go('/shift-start'),
                    ),
                  ),
                ],
              ),
            ),
          // Search
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _search = v),
              decoration: const InputDecoration(
                hintText: 'Search products...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
          // Product grid
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Text('No products found.',
                        style: TextStyle(color: AppColors.textSecondary)))
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 0.85,
                    ),
                    itemCount: filtered.length,
                    itemBuilder: (ctx, i) {
                      final p = filtered[i];
                      final fs = stock.finishedById(p.id);
                      return Stack(
                        children: [
                          ProductCard(
                            product: p,
                            stock: fs,
                            onTap: shift != null
                                ? () => _addToOrder(p)
                                : () {
                                    ScaffoldMessenger.of(context)
                                        .hideCurrentSnackBar();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: const Text(
                                            'Open a shift first to take orders.'),
                                        backgroundColor: AppColors.statusLow,
                                        action: SnackBarAction(
                                          label: 'Open Shift',
                                          textColor: Colors.white,
                                          onPressed: () =>
                                              context.go('/shift-start'),
                                        ),
                                      ),
                                    );
                                  },
                          ),
                          if ((_orderQty[p.id] ?? 0) > 0)
                            Positioned(
                              top: 8,
                              right: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryGreen,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '${_orderQty[p.id]}',
                                  style: GoogleFonts.inter(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white),
                                ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: _itemCount > 0
          ? AnimatedPadding(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.only(bottom: _showFab ? 76.0 : 0.0),
              child: FloatingActionButton.extended(
                onPressed: () => _showCurrentOrder(context, auth),
                backgroundColor: AppColors.primaryGreen,
                icon: const Icon(Icons.shopping_cart_rounded, color: Colors.white),
                label: Text(
                  '$_itemCount items · ₱${_orderTotal.toStringAsFixed(2)}',
                  style: GoogleFonts.inter(
                      color: Colors.white, fontWeight: FontWeight.w600),
                ),
              ),
            )
          : null,
    );
  }

  void _showCurrentOrder(BuildContext context, AuthProvider auth) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CurrentOrderSheet(
        items: _orderItems,
        onQtyChanged: (productId, qty) {
          setState(() {
            if (qty <= 0) {
              _orderQty.remove(productId);
            } else {
              _orderQty[productId] = qty;
            }
          });
        },
        onClear: _clearOrder,
        onCompleted: _clearOrder,
        employeeId: auth.employee?.uid ?? '',
        shiftId: context.read<ShiftProvider>().currentShift?.id ?? '',
      ),
    );
  }
}

class _ShiftStatusBar extends StatelessWidget {
  final dynamic shift;
  final double orderTotal;

  const _ShiftStatusBar({required this.shift, required this.orderTotal});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: AppColors.primaryGreen.withValues(alpha: 0.08),
      child: Row(children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: AppColors.primaryGreen,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          'Shift Open',
          style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.primaryGreen),
        ),
        const SizedBox(width: 16),
        Text(
          'Cash: ₱${shift.startupCash.toStringAsFixed(0)}',
          style: GoogleFonts.inter(
              fontSize: 12, color: AppColors.textSecondary),
        ),
        const Spacer(),
        if (orderTotal > 0)
          Text(
            'Order: ₱${orderTotal.toStringAsFixed(2)}',
            style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary),
          ),
      ]),
    );
  }
}

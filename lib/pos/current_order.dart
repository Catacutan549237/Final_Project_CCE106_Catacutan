import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../shared/widgets/app_theme.dart';
import '../shared/services/firestore_service.dart';
import '../shared/models/product.dart';
import 'payment_method.dart';

class OrderItem {
  final Product product;
  int quantity;
  OrderItem({required this.product, required this.quantity});
  double get subtotal => product.price * quantity;
}

// Current Order bottom sheet
class CurrentOrderSheet extends StatefulWidget {
  final List<OrderItem> items;
  final void Function(String productId, int qty) onQtyChanged;
  final VoidCallback onClear;
  final VoidCallback onCompleted;
  final String employeeId;
  final String shiftId;

  const CurrentOrderSheet({
    super.key,
    required this.items,
    required this.onQtyChanged,
    required this.onClear,
    required this.onCompleted,
    required this.employeeId,
    required this.shiftId,
  });

  @override
  State<CurrentOrderSheet> createState() => _CurrentOrderSheetState();
}

class _CurrentOrderSheetState extends State<CurrentOrderSheet> {
  String _paymentMethod = 'cash';
  bool _processing = false;
  late List<OrderItem> _localItems;

  @override
  void initState() {
    super.initState();
    _localItems = widget.items
        .map((e) => OrderItem(product: e.product, quantity: e.quantity))
        .toList();
  }

  double get _total =>
      _localItems.fold(0, (sum, i) => sum + i.subtotal);

  Future<void> _completeSale() async {
    if (widget.shiftId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No open shift. Cannot complete sale.')),
      );
      return;
    }
    setState(() => _processing = true);
    final fs = FirestoreService();
    try {
      await fs.completeSale(
        employeeId: widget.employeeId,
        shiftId: widget.shiftId,
        totalAmount: _total,
        paymentMethod: _paymentMethod,
        items: _localItems
            .map((i) => {
                  'productId': i.product.id,
                  'productName': i.product.name,
                  'quantity': i.quantity,
                  'unitPrice': i.product.price,
                  'subtotal': i.subtotal,
                })
            .toList(),
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onCompleted();
      showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        builder: (_) => PaymentConfirmationSheet(
          total: _total,
          paymentMethod: _paymentMethod,
        ),
      );
    } catch (e) {
      setState(() => _processing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.cardBorder,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Current Order',
                    style: Theme.of(context).textTheme.titleLarge),
                TextButton.icon(
                  icon: const Icon(Icons.delete_outline_rounded, size: 16),
                  label: const Text('Clear'),
                  style: TextButton.styleFrom(
                      foregroundColor: AppColors.statusLow),
                  onPressed: () {
                    widget.onClear();
                    Navigator.of(context).pop();
                  },
                ),
              ],
            ),
          ),
          // Items
          ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.38),
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              itemCount: _localItems.length,
              separatorBuilder: (_, _) =>
                  Divider(height: 1, color: AppColors.cardBorder),
              itemBuilder: (ctx, i) {
                final item = _localItems[i];
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(children: [
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.product.name,
                                style: GoogleFonts.inter(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14)),
                            Text(
                                '₱${item.product.price.toStringAsFixed(2)} × ${item.quantity}',
                                style: GoogleFonts.inter(
                                    fontSize: 12,
                                    color: AppColors.textSecondary)),
                          ]),
                    ),
                    _QtyStepper(
                      qty: item.quantity,
                      onChanged: (v) {
                        setState(() {
                          if (v <= 0) {
                            _localItems.removeAt(i);
                          } else {
                            item.quantity = v;
                          }
                        });
                        widget.onQtyChanged(item.product.id, v);
                      },
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '₱${item.subtotal.toStringAsFixed(2)}',
                      style: GoogleFonts.inter(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: AppColors.primaryGreen),
                    ),
                  ]),
                );
              },
            ),
          ),
          Divider(height: 1, color: AppColors.cardBorder),
          // Payment method
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Payment Method',
                    style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _PayChip(
                      label: 'Cash',
                      icon: Icons.payments_rounded,
                      selected: _paymentMethod == 'cash',
                      onTap: () => setState(() => _paymentMethod = 'cash'),
                    ),
                    const SizedBox(width: 8),
                    _PayChip(
                      label: 'GCash',
                      icon: Icons.phone_android_rounded,
                      selected: _paymentMethod == 'gcash',
                      onTap: () => setState(() => _paymentMethod = 'gcash'),
                    ),
                    const SizedBox(width: 8),
                    _PayChip(
                      label: 'Maya',
                      icon: Icons.credit_card_rounded,
                      selected: _paymentMethod == 'maya',
                      onTap: () => setState(() => _paymentMethod = 'maya'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Total + Complete
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Row(children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('TOTAL',
                    style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: AppColors.textSecondary)),
                Text(
                  '₱${_total.toStringAsFixed(2)}',
                  style: GoogleFonts.inter(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary),
                ),
              ]),
              const Spacer(),
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  icon: _processing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Complete Sale'),
                  onPressed: _processing ? null : _completeSale,
                ),
              ),
            ]),
          ),
        ],
      ),
    );
  }
}

class _QtyStepper extends StatelessWidget {
  final int qty;
  final ValueChanged<int> onChanged;

  const _QtyStepper({required this.qty, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      _StepBtn(
          icon: Icons.remove_rounded,
          onTap: () => onChanged(qty - 1)),
      Container(
        width: 36,
        alignment: Alignment.center,
        child: Text('$qty',
            style: GoogleFonts.inter(
                fontWeight: FontWeight.w600, fontSize: 14)),
      ),
      _StepBtn(
          icon: Icons.add_rounded,
          onTap: () => onChanged(qty + 1)),
    ]);
  }
}

class _StepBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _StepBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.cardBorder),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 14, color: AppColors.textPrimary),
      ),
    );
  }
}

class _PayChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _PayChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primaryGreen
              : AppColors.bgSubtle,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.primaryGreen : AppColors.cardBorder,
          ),
        ),
        child: Row(children: [
          Icon(icon,
              size: 14, color: selected ? Colors.white : AppColors.textSecondary),
          const SizedBox(width: 5),
          Text(label,
              style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color:
                      selected ? Colors.white : AppColors.textPrimary)),
        ]),
      ),
    );
  }
}

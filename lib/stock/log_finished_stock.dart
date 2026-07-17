import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../shared/widgets/app_theme.dart';
import '../shared/providers/auth_provider.dart';
import '../shared/providers/stock_provider.dart';
import '../shared/services/firestore_service.dart';
import '../shared/models/product.dart';
import '../shared/models/recipe_item.dart';

// Log Finished Stock
class LogFinishedStockPage extends StatefulWidget {
  const LogFinishedStockPage({super.key});

  @override
  State<LogFinishedStockPage> createState() => _LogFinishedStockPageState();
}

class _LogFinishedStockPageState extends State<LogFinishedStockPage> {
  Product? _selected;
  List<RecipeItem> _selectedRecipe = [];
  bool _loadingRecipe = false;
  final _qtyCtrl = TextEditingController();
  bool _saving = false;
  final _fs = FirestoreService();

  @override
  void dispose() {
    _qtyCtrl.dispose();
    super.dispose();
  }

  Future<void> _onProductSelected(Product prod) async {
    setState(() {
      _selected = prod;
      _selectedRecipe = [];
      _loadingRecipe = true;
    });
    try {
      final recipe = await _fs.streamProductRecipe(prod.id).first;
      if (!mounted) return;
      setState(() {
        _selectedRecipe = recipe;
        _loadingRecipe = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingRecipe = false);
    }
  }

  Future<void> _save() async {
    if (_selected == null || _qtyCtrl.text.isEmpty) return;
    final qty = double.tryParse(_qtyCtrl.text);
    if (qty == null || qty <= 0) return;

    // Guard: product must have a recipe
    if (_selectedRecipe.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '"${_selected!.name}" has no ingredients mapped. Go to More → Manage Products and add a recipe first.',
              ),
            ),
          ]),
          backgroundColor: Colors.orange[700],
          duration: const Duration(seconds: 5),
          action: SnackBarAction(
            label: 'OK',
            textColor: Colors.white,
            onPressed: () {},
          ),
        ),
      );
      return;
    }

    setState(() => _saving = true);
    final auth = context.read<AuthProvider>();
    final savedName = _selected!.name; // capture name before clearing

    try {
      await _fs.logFinishedStock(
        productId: _selected!.id,
        qty: qty,
        encodedBy: auth.employee?.uid ?? '',
      );
      if (!mounted) return;
      _qtyCtrl.clear();
      setState(() {
        _saving = false;
        _selected = null;
        _selectedRecipe = [];
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
            const SizedBox(width: 10),
            Expanded(child: Text('Finished stock logged for $savedName!')),
          ]),
          backgroundColor: AppColors.primaryGreen,
          duration: const Duration(seconds: 3),
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to log stock: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final stock = context.watch<StockProvider>();

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: const Text('Log Finished Stock')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Log Grilled Products Ready',
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(
              'Select the product and enter how many were just finished from the grill.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 28),
            Text('Product',
                style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary)),
            const SizedBox(height: 8),
            if (stock.products.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.bgSubtle,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Row(children: [
                  Icon(Icons.info_outline_rounded, color: AppColors.textSecondary),
                  const SizedBox(width: 10),
                  Text('No products found.',
                      style: TextStyle(color: AppColors.textSecondary)),
                ]),
              )
            else
              Container(
                decoration: BoxDecoration(
                  color: AppColors.bgSubtle,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Column(
                  children: stock.products.map((prod) {
                    final fs = stock.finishedById(prod.id);
                    final sel = _selected?.id == prod.id;
                    return ListTile(
                      onTap: () => _onProductSelected(prod),
                      title: Text(prod.name,
                          style: GoogleFonts.inter(
                              fontWeight: FontWeight.w500)),
                      subtitle: Text(
                          'In stock: ${fs?.currentQty.toStringAsFixed(1) ?? '0'} ${prod.unit}',
                          style: GoogleFonts.inter(
                              fontSize: 11, color: AppColors.textSecondary)),
                      trailing: sel
                          ? Icon(Icons.check_circle_rounded,
                              color: AppColors.primaryGreen)
                          : Icon(Icons.circle_outlined,
                              color: AppColors.cardBorder),
                      selected: sel,
                      selectedTileColor:
                          AppColors.primaryGreen.withValues(alpha: 0.08),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    );
                  }).toList(),
                ),
              ),

            // Recipe preview section
            if (_selected != null) ...[
              const SizedBox(height: 20),
              _buildRecipeSection(),
            ],

            const SizedBox(height: 24),
            TextField(
              controller: _qtyCtrl,
              keyboardType: TextInputType.number,
              enabled: _selected != null,
              decoration: InputDecoration(
                labelText: 'Quantity finished',
                suffixText: _selected?.unit ?? 'pcs',
                prefixIcon: const Icon(Icons.local_fire_department_rounded),
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: _saving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.inventory_rounded, size: 18),
                label: const Text('Log Finished Stock'),
                onPressed: (_selected != null && !_saving) ? _save : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecipeSection() {
    if (_loadingRecipe) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(12),
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    if (_selectedRecipe.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.orange.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.orange.withValues(alpha: 0.4)),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'No ingredients mapped!',
                  style: GoogleFonts.inter(
                      fontWeight: FontWeight.w700, color: Colors.orange[800]),
                ),
                const SizedBox(height: 4),
                Text(
                  'Go to More → Manage Products → tap "${_selected!.name}" and add the ingredients used per unit. This is required before logging stock.',
                  style: GoogleFonts.inter(
                      fontSize: 12, color: Colors.orange[700]),
                ),
              ],
            ),
          ),
        ]),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Ingredients to be deducted per unit:',
            style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.primaryGreen.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: AppColors.primaryGreen.withValues(alpha: 0.2)),
          ),
          child: Column(
            children: _selectedRecipe.map((item) {
              final qty = double.tryParse(_qtyCtrl.text) ?? 1;
              final totalDeduct = item.amountPerUnit * qty;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(children: [
                      const Icon(Icons.kitchen_rounded, size: 14, color: Colors.green),
                      const SizedBox(width: 6),
                      Text(item.ingredientName,
                          style: GoogleFonts.inter(
                              fontSize: 13, fontWeight: FontWeight.w500)),
                    ]),
                    Text(
                      '${item.amountPerUnit} ${item.unit}/unit  ×${qty > 0 ? qty.toStringAsFixed(0) : '?'} = ${totalDeduct.toStringAsFixed(1)} ${item.unit}',
                      style: GoogleFonts.inter(
                          fontSize: 11, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

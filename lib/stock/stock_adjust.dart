import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../shared/widgets/app_theme.dart';
import '../shared/providers/auth_provider.dart';
import '../shared/providers/stock_provider.dart';
import '../shared/services/firestore_service.dart';

// Stock Adjust (Out / Correction)
class StockAdjustPage extends StatefulWidget {
  const StockAdjustPage({super.key});

  @override
  State<StockAdjustPage> createState() => _StockAdjustPageState();
}

class _StockAdjustPageState extends State<StockAdjustPage> {
  String _itemType = 'ingredient'; // 'ingredient' | 'product'
  String? _selectedId;
  final _qtyCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _qtyCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_selectedId == null || _qtyCtrl.text.isEmpty || _reasonCtrl.text.isEmpty) return;
    final qty = double.tryParse(_qtyCtrl.text);
    if (qty == null || qty <= 0) return; // Always input a positive deduction amount

    setState(() => _saving = true);
    final auth = context.read<AuthProvider>();
    final fs = FirestoreService();
    
    try {
      await fs.adjustStock(
        itemId: _selectedId!,
        itemType: _itemType,
        qtyDeduction: qty,
        reason: _reasonCtrl.text.trim(),
        encodedBy: auth.employee?.uid ?? '',
      );
      
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Stock adjustment recorded.'),
          backgroundColor: AppColors.primaryGreen,
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed: $e'), backgroundColor: Colors.red),
      );
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final stock = context.watch<StockProvider>();

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: const Text('Adjust Stock')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Log Missing/Spoiled Stock',
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(
              'Select an item and enter the amount to deduct.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 28),
            
            // Type Selector
            Row(
              children: [
                Expanded(
                  child: _buildTypeButton('Raw Ingredient', 'ingredient'),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildTypeButton('Finished Product', 'product'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            
            // Item Selector
            Text('Select Item',
                style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary)),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: AppColors.bgSubtle,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardBorder),
              ),
              constraints: const BoxConstraints(maxHeight: 250),
              child: SingleChildScrollView(
                child: Column(
                  children: _itemType == 'ingredient'
                      ? stock.rawIngredients.map((ing) {
                          final sel = _selectedId == ing.id;
                          return ListTile(
                            onTap: () => setState(() => _selectedId = ing.id),
                            title: Text(ing.name,
                                style: GoogleFonts.inter(
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textPrimary)),
                            subtitle: Text(
                                'Current: ${ing.currentStock.toStringAsFixed(1)} ${ing.unit}',
                                style: GoogleFonts.inter(
                                    fontSize: 11, color: AppColors.textSecondary)),
                            trailing: sel
                                ? Icon(Icons.check_circle_rounded,
                                    color: AppColors.primaryGreen)
                                : null,
                          );
                        }).toList()
                      : stock.finishedStock.map((f) {
                          final sel = _selectedId == f.productId;
                          final p = stock.productById(f.productId);
                          return ListTile(
                            onTap: () => setState(() => _selectedId = f.productId),
                            title: Text(p?.name ?? f.productId,
                                style: GoogleFonts.inter(
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textPrimary)),
                            subtitle: Text(
                                'Current: ${f.currentQty.toStringAsFixed(1)} ${p?.unit ?? ''}',
                                style: GoogleFonts.inter(
                                    fontSize: 11, color: AppColors.textSecondary)),
                            trailing: sel
                                ? Icon(Icons.check_circle_rounded,
                                    color: AppColors.primaryGreen)
                                : null,
                          );
                        }).toList(),
                ),
              ),
            ),
            const SizedBox(height: 20),
            
            // Quantity Input
            TextField(
              controller: _qtyCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Quantity to Deduct',
                prefixIcon: const Icon(Icons.remove_circle_outline_rounded),
                filled: true,
                fillColor: AppColors.bgSubtle,
              ),
            ),
            const SizedBox(height: 16),
            
            // Reason Input
            TextField(
              controller: _reasonCtrl,
              decoration: InputDecoration(
                labelText: 'Reason (e.g. Missing, Spoiled)',
                prefixIcon: const Icon(Icons.notes_rounded),
                filled: true,
                fillColor: AppColors.bgSubtle,
              ),
            ),
            const SizedBox(height: 40),
            
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Deduct Stock'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeButton(String title, String type) {
    final sel = _itemType == type;
    return GestureDetector(
      onTap: () {
        if (!sel) {
          setState(() {
            _itemType = type;
            _selectedId = null;
          });
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: sel ? AppColors.primaryGreen : AppColors.bgSubtle,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: sel ? AppColors.primaryGreen : AppColors.cardBorder,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          title,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: sel ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

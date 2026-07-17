import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../shared/widgets/app_theme.dart';
import '../shared/providers/auth_provider.dart';
import '../shared/providers/stock_provider.dart';
import '../shared/services/firestore_service.dart';
import '../shared/models/raw_ingredient.dart';

// Raw Stock In
class RawStockInPage extends StatefulWidget {
  const RawStockInPage({super.key});

  @override
  State<RawStockInPage> createState() => _RawStockInPageState();
}

class _RawStockInPageState extends State<RawStockInPage> {
  RawIngredient? _selected;
  final _qtyCtrl = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _qtyCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_selected == null || _qtyCtrl.text.isEmpty) return;
    final qty = double.tryParse(_qtyCtrl.text);
    if (qty == null || qty <= 0) return;

    setState(() => _saving = true);
    final auth = context.read<AuthProvider>();
    final fs = FirestoreService();
    await fs.logRawStockIn(
      ingredientId: _selected!.id,
      qty: qty,
      encodedBy: auth.employee?.uid ?? '',
    );
    if (!mounted) return;
    setState(() => _saving = false);
    _qtyCtrl.clear();
    setState(() => _selected = null);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Stock-in recorded for ${_selected?.name ?? ''}'),
        backgroundColor: AppColors.primaryGreen,
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final stock = context.watch<StockProvider>();

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: const Text('Raw Stock-In')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Log Incoming Raw Ingredient',
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(
              'Select the ingredient and enter the quantity received.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 28),
            // Ingredient selector
            Text('Ingredient',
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
              child: Column(
                children: stock.rawIngredients.map((ing) {
                  final sel = _selected?.id == ing.id;
                  return ListTile(
                    onTap: () => setState(() => _selected = ing),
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
            const SizedBox(height: 24),
            // Quantity
            TextField(
              controller: _qtyCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Quantity received',
                suffixText: _selected?.unit ?? '',
                prefixIcon: const Icon(Icons.add_rounded),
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
                    : const Icon(Icons.save_rounded, size: 18),
                label: const Text('Record Stock-In'),
                onPressed: (_selected != null && !_saving) ? _save : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

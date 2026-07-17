import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/rendering.dart';
import '../shared/widgets/app_theme.dart';
import '../shared/widgets/alerts.dart';
import '../shared/providers/stock_provider.dart';
import '../shared/models/raw_ingredient.dart';
import '../shared/services/firestore_service.dart';

class ManageIngredientsPage extends StatefulWidget {
  const ManageIngredientsPage({super.key});
  @override
  State<ManageIngredientsPage> createState() => _ManageIngredientsPageState();
}

class _ManageIngredientsPageState extends State<ManageIngredientsPage> {
  final _fs = FirestoreService();
  bool _showArchived = false;
  bool _showFab = true;

  void _showForm([RawIngredient? ingredient]) {
    showDialog(
      context: context,
      builder: (ctx) => _IngredientFormDialog(ingredient: ingredient, fs: _fs),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stock = context.watch<StockProvider>();
    final ingredients = stock.rawIngredients;

    return Scaffold(
      backgroundColor: AppColors.bgSubtle,
      appBar: AppBar(
        title: Text(_showArchived ? 'Archived Ingredients' : 'Manage Ingredients'),
        backgroundColor: AppColors.bgSubtle,
        actions: [
          IconButton(
            icon: Icon(_showArchived ? Icons.kitchen_rounded : Icons.archive_rounded),
            tooltip: _showArchived ? 'View Active' : 'View Archived',
            onPressed: () => setState(() => _showArchived = !_showArchived),
          ),
        ],
      ),
      floatingActionButton: _showArchived
          ? null
          : AnimatedPadding(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.only(bottom: _showFab ? 76.0 : 0.0),
              child: FloatingActionButton(
                onPressed: () => _showForm(),
                backgroundColor: AppColors.primaryGreen,
                child: const Icon(Icons.add_rounded),
              ),
            ),
      body: NotificationListener<UserScrollNotification>(
        onNotification: (notification) {
          if (notification.direction == ScrollDirection.forward) {
            if (!_showFab) setState(() => _showFab = true);
          } else if (notification.direction == ScrollDirection.reverse) {
            if (_showFab) setState(() => _showFab = false);
          }
          return false;
        },
        child: _showArchived
          ? StreamBuilder<List<RawIngredient>>(
              stream: _fs.streamRawIngredients(archivedOnly: true),
              builder: (ctx, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final archived = snap.data ?? [];
                if (archived.isEmpty) {
                  return const Center(child: Text('No archived ingredients.'));
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: archived.length,
                  itemBuilder: (ctx, i) {
                    final ing = archived[i];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.grey.shade200,
                          child: Icon(Icons.archive_rounded, color: AppColors.textSecondary),
                        ),
                        title: Text(ing.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('${ing.currentStock} ${ing.unit}'),
                        trailing: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryGreen,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          icon: const Icon(Icons.restore_rounded, size: 16, color: Colors.white),
                          label: const Text('Restore', style: TextStyle(color: Colors.white, fontSize: 12)),
                          onPressed: () async {
                            final confirm = await AppAlerts.showConfirmDialog(
                              context: context,
                              title: 'Restore Ingredient',
                              content: 'Do you want to restore "${ing.name}" to the active ingredients list?',
                            );
                            if (confirm) {
                              await _fs.restoreRawIngredient(ing.id);
                              if (context.mounted) {
                                AppAlerts.showSuccess(context, 'Ingredient restored successfully.');
                              }
                            }
                          },
                        ),
                      ),
                    );
                  },
                );
              },
            )
          : ingredients.isEmpty
              ? const Center(child: Text('No ingredients found.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: ingredients.length,
                  itemBuilder: (ctx, i) {
                    final ing = ingredients[i];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppColors.rawInTag.withValues(alpha: 0.2),
                          child: Icon(Icons.kitchen_rounded, color: AppColors.rawInTag),
                        ),
                        title: Text(ing.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('${ing.currentStock} ${ing.unit}'),
                        onTap: () => _showForm(ing),
                      ),
                    );
                  },
                ),
      ),
    );
  }
}

class _IngredientFormDialog extends StatefulWidget {
  final RawIngredient? ingredient;
  final FirestoreService fs;
  const _IngredientFormDialog({this.ingredient, required this.fs});

  @override
  State<_IngredientFormDialog> createState() => _IngredientFormDialogState();
}

class _IngredientFormDialogState extends State<_IngredientFormDialog> {
  final _nameCtrl = TextEditingController();
  final _unitCtrl = TextEditingController();
  final _lowStockCtrl = TextEditingController();
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    if (widget.ingredient != null) {
      _nameCtrl.text = widget.ingredient!.name;
      _unitCtrl.text = widget.ingredient!.unit;
      _lowStockCtrl.text = widget.ingredient!.lowStockThreshold.toString();
    }
  }

  Future<void> _save() async {
    if (_nameCtrl.text.isEmpty || _unitCtrl.text.isEmpty) return;
    final newName = _nameCtrl.text.trim();

    final stockProv = context.read<StockProvider>();
    final isDuplicate = stockProv.rawIngredients.any((ing) {
      if (widget.ingredient != null && ing.id == widget.ingredient!.id) return false;
      return ing.name.toLowerCase() == newName.toLowerCase();
    });

    if (isDuplicate) {
      AppAlerts.showError(context, 'An ingredient with this name already exists.');
      return;
    }

    setState(() => _loading = true);

    try {
      final data = {
        'ingredient_name': newName,
        'unit_measure': _unitCtrl.text.trim(),
        'low_stock_threshold': double.tryParse(_lowStockCtrl.text) ?? 10.0,
        if (widget.ingredient == null) 'current_stock': 0.0,
      };

      if (widget.ingredient == null) {
        final ing = RawIngredient(
          id: '',
          name: data['ingredient_name'] as String,
          unit: data['unit_measure'] as String,
          currentStock: 0.0,
          lowStockThreshold: data['low_stock_threshold'] as double,
        );
        await widget.fs.createRawIngredient(ing);
      } else {
        await widget.fs.updateRawIngredient(widget.ingredient!.id, data);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) AppAlerts.showError(context, 'Save failed: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.bg,
      title: Text(widget.ingredient == null ? 'Add Ingredient' : 'Edit Ingredient'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Name')),
            const SizedBox(height: 12),
            TextField(controller: _unitCtrl, decoration: const InputDecoration(labelText: 'Unit (e.g. kg, ml)')),
            const SizedBox(height: 12),
            TextField(controller: _lowStockCtrl, decoration: const InputDecoration(labelText: 'Low Stock Threshold'), keyboardType: TextInputType.number),
          ],
        ),
      ),
      actions: [
        if (widget.ingredient != null)
          IconButton(
            icon: Icon(Icons.delete_rounded, color: AppColors.statusLow),
            tooltip: 'Archive Ingredient',
            onPressed: () async {
              final confirm = await AppAlerts.showConfirmDialog(
                context: context,
                title: 'Archive Ingredient',
                content: 'Are you sure you want to archive "${widget.ingredient!.name}"?',
              );
              if (confirm) {
                try {
                  await widget.fs.archiveRawIngredient(widget.ingredient!.id);
                  if (context.mounted) {
                    AppAlerts.showSuccess(context, 'Ingredient archived successfully.');
                    Navigator.pop(context);
                  }
                } catch (e) {
                  if (context.mounted) AppAlerts.showError(context, 'Archive failed: $e');
                }
              }
            },
          ),
        const Spacer(),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: _loading ? null : _save,
          child: _loading ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Save'),
        ),
      ],
    );
  }
}

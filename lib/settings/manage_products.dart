import 'dart:convert';
import 'package:flutter/rendering.dart';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../shared/widgets/app_theme.dart';
import '../shared/widgets/alerts.dart';
import '../shared/providers/stock_provider.dart';
import '../shared/models/product.dart';
import '../shared/models/recipe_item.dart';
import '../shared/models/raw_ingredient.dart';
import '../shared/services/firestore_service.dart';

class ManageProductsPage extends StatefulWidget {
  const ManageProductsPage({super.key});
  @override
  State<ManageProductsPage> createState() => _ManageProductsPageState();
}

class _ManageProductsPageState extends State<ManageProductsPage> {
  final _fs = FirestoreService();
  bool _showArchived = false;
  bool _showFab = true;

  void _showForm([Product? product]) {
    showDialog(
      context: context,
      builder: (ctx) => _ProductFormDialog(product: product, fs: _fs),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stock = context.watch<StockProvider>();
    final products = stock.products;

    return Scaffold(
      backgroundColor: AppColors.bgSubtle,
      appBar: AppBar(
        title: Text(_showArchived ? 'Archived Products' : 'Manage Products'),
        backgroundColor: AppColors.bgSubtle,
        actions: [
          IconButton(
            icon: Icon(_showArchived ? Icons.fastfood_rounded : Icons.archive_rounded),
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
          ? StreamBuilder<List<Product>>(
              stream: _fs.streamProducts(archivedOnly: true),
              builder: (ctx, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final archived = snap.data ?? [];
                if (archived.isEmpty) {
                  return const Center(child: Text('No archived products.'));
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: archived.length,
                  itemBuilder: (ctx, i) {
                    final p = archived[i];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: p.imageUrl != null && p.imageUrl!.isNotEmpty
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: p.imageUrl!.startsWith('data:image')
                                    ? Image.memory(
                                        base64Decode(p.imageUrl!.split(',').last),
                                        width: 50,
                                        height: 50,
                                        fit: BoxFit.cover,
                                        errorBuilder: (ctx, err, stack) => const Icon(Icons.image_not_supported),
                                      )
                                    : Image.network(
                                        p.imageUrl!,
                                        width: 50,
                                        height: 50,
                                        fit: BoxFit.cover,
                                        errorBuilder: (ctx, err, stack) => const Icon(Icons.image_not_supported),
                                      ),
                              )
                            : Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                    color: Colors.grey[200], borderRadius: BorderRadius.circular(8)),
                                child: const Icon(Icons.fastfood_rounded),
                              ),
                        title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('₱${p.price.toStringAsFixed(2)} / ${p.unit}'),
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
                              title: 'Restore Product',
                              content: 'Do you want to restore "${p.name}" to the active menu?',
                            );
                            if (confirm) {
                              await _fs.restoreProduct(p.id);
                              if (context.mounted) {
                                AppAlerts.showSuccess(context, 'Product restored successfully.');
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
          : products.isEmpty
              ? const Center(child: Text('No products found.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: products.length,
                  itemBuilder: (ctx, i) {
                    final p = products[i];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: p.imageUrl != null && p.imageUrl!.isNotEmpty
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: p.imageUrl!.startsWith('data:image')
                                    ? Image.memory(
                                        base64Decode(p.imageUrl!.split(',').last),
                                        width: 50,
                                        height: 50,
                                        fit: BoxFit.cover,
                                        errorBuilder: (ctx, err, stack) => const Icon(Icons.image_not_supported),
                                      )
                                    : Image.network(
                                        p.imageUrl!,
                                        width: 50,
                                        height: 50,
                                        fit: BoxFit.cover,
                                        errorBuilder: (ctx, err, stack) => const Icon(Icons.image_not_supported),
                                      ),
                              )
                            : Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                    color: Colors.grey[200], borderRadius: BorderRadius.circular(8)),
                                child: const Icon(Icons.fastfood_rounded),
                              ),
                        title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('₱${p.price.toStringAsFixed(2)} / ${p.unit}'),
                        trailing: Switch(
                          value: p.active,
                          activeThumbColor: AppColors.primaryGreen,
                          onChanged: (val) => _fs.updateProduct(p.id, {'active': val}),
                        ),
                        onTap: () => _showForm(p),
                      ),
                    );
                  },
                ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Product Form Dialog
// ─────────────────────────────────────────────────────────────────────────────

class _ProductFormDialog extends StatefulWidget {
  final Product? product;
  final FirestoreService fs;
  const _ProductFormDialog({this.product, required this.fs});

  @override
  State<_ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<_ProductFormDialog> {
  final _nameCtrl = TextEditingController();
  final _unitCtrl = TextEditingController(text: 'pc');
  final _priceCtrl = TextEditingController();
  Uint8List? _imageBytes;
  bool _loading = false;

  final List<RecipeItem> _recipeItems = [];

  @override
  void initState() {
    super.initState();
    if (widget.product != null) {
      _nameCtrl.text = widget.product!.name;
      _unitCtrl.text = widget.product!.unit;
      _priceCtrl.text = widget.product!.price.toString();
      _loadExistingRecipe();
    }
  }

  Future<void> _loadExistingRecipe() async {
    if (widget.product == null) return;
    final stream = widget.fs.streamProductRecipe(widget.product!.id);
    final items = await stream.first;
    if (mounted) setState(() => _recipeItems.addAll(items));
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 300,
      maxHeight: 300,
      imageQuality: 70,
    );
    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      setState(() => _imageBytes = bytes);
    }
  }

  void _showAddIngredientDialog(List<RawIngredient> ingredients) {
    RawIngredient? selected = ingredients.isNotEmpty ? ingredients.first : null;
    final amtCtrl = TextEditingController(text: '1');

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          backgroundColor: AppColors.bg,
          title: const Text('Add Ingredient to Recipe'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Ingredient', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
              const SizedBox(height: 6),
              DropdownButtonFormField<RawIngredient>(
                dropdownColor: AppColors.bg,
                initialValue: selected,
                isExpanded: true,
                items: ingredients
                    .map((ing) => DropdownMenuItem(
                          value: ing,
                          child: Text(ing.name, overflow: TextOverflow.ellipsis),
                        ))
                    .toList(),
                onChanged: (v) => setSt(() => selected = v),
                decoration: const InputDecoration(border: OutlineInputBorder()),
              ),
              const SizedBox(height: 16),
              Text(
                'Amount per 1 ${_unitCtrl.text.isEmpty ? 'unit' : _unitCtrl.text}',
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: amtCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  border: const OutlineInputBorder(),
                  suffixText: selected?.unit ?? '',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                if (selected == null) return;
                final amt = double.tryParse(amtCtrl.text) ?? 1.0;
                final alreadyAdded = _recipeItems.any((r) => r.ingredientId == selected!.id);
                if (!alreadyAdded) {
                  setState(() {
                    _recipeItems.add(RecipeItem(
                      ingredientId: selected!.id,
                      ingredientName: selected!.name,
                      unit: selected!.unit,
                      amountPerUnit: amt,
                    ));
                  });
                }
                Navigator.pop(ctx);
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (_nameCtrl.text.isEmpty || _priceCtrl.text.isEmpty) return;
    final newName = _nameCtrl.text.trim();

    final stockProv = context.read<StockProvider>();
    final isDuplicate = stockProv.products.any((p) {
      if (widget.product != null && p.id == widget.product!.id) return false;
      return p.name.toLowerCase() == newName.toLowerCase();
    });

    if (isDuplicate) {
      AppAlerts.showError(context, 'A product with this name already exists.');
      return;
    }

    setState(() => _loading = true);

    String? finalImageUrl = widget.product?.imageUrl;
    if (_imageBytes != null) {
      final base64String = base64Encode(_imageBytes!);
      finalImageUrl = 'data:image/jpeg;base64,$base64String';
    }

    final data = {
      'product_name': newName,
      'unit': _unitCtrl.text.trim(),
      'price': double.tryParse(_priceCtrl.text) ?? 0.0,
      'image_url': finalImageUrl,
    };

    try {
      String productId;
      if (widget.product == null) {
        final p = Product(
          id: '',
          name: data['product_name'] as String,
          unit: data['unit'] as String,
          price: data['price'] as double,
          imageUrl: data['image_url'] as String?,
        );
        productId = await widget.fs.createProduct(p);
      } else {
        productId = widget.product!.id;
        await widget.fs.updateProduct(productId, data);
      }

      await widget.fs.saveProductRecipe(productId, _recipeItems);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) AppAlerts.showError(context, 'Save failed: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final stock = context.read<StockProvider>();
    final ingredients = stock.rawIngredients;

    return AlertDialog(
      backgroundColor: AppColors.bg,
      title: Text(widget.product == null ? 'Add Product' : 'Edit Product'),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(labelText: 'Product Name')),
              const SizedBox(height: 12),
              TextField(
                  controller: _priceCtrl,
                  decoration: const InputDecoration(labelText: 'Price (₱)'),
                  keyboardType: TextInputType.number),
              const SizedBox(height: 12),
              TextField(
                  controller: _unitCtrl,
                  decoration: const InputDecoration(labelText: 'Unit sold (e.g. pc, serving)')),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: _imageBytes != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.memory(_imageBytes!, fit: BoxFit.cover),
                          )
                        : widget.product?.imageUrl != null &&
                                widget.product!.imageUrl!.isNotEmpty
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: widget.product!.imageUrl!.startsWith('data:image')
                                    ? Image.memory(
                                        base64Decode(widget.product!.imageUrl!.split(',').last),
                                        fit: BoxFit.cover)
                                    : Image.network(widget.product!.imageUrl!,
                                        fit: BoxFit.cover),
                              )
                            : const Icon(Icons.image_outlined, color: Colors.grey),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.upload_file_rounded),
                      label: const Text('Choose Image'),
                      onPressed: _pickImage,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Ingredients Used (per 1 unit)',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add'),
                    onPressed: ingredients.isEmpty
                        ? null
                        : () => _showAddIngredientDialog(ingredients),
                  ),
                ],
              ),
              if (ingredients.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'No ingredients available. Add ingredients first.',
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                )
              else if (_recipeItems.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'No ingredients added yet.',
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _recipeItems.length,
                  itemBuilder: (ctx, i) {
                    final item = _recipeItems[i];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      leading: const Icon(Icons.kitchen_rounded, size: 20),
                      title: Text(item.ingredientName),
                      subtitle: Text('${item.amountPerUnit} ${item.unit} per unit'),
                      trailing: IconButton(
                        icon: const Icon(Icons.close, size: 18, color: Colors.red),
                        onPressed: () => setState(() => _recipeItems.removeAt(i)),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
      actions: [
        if (widget.product != null)
          IconButton(
            icon: Icon(Icons.delete_rounded, color: AppColors.statusLow),
            tooltip: 'Archive Product',
            onPressed: () async {
              final confirm = await AppAlerts.showConfirmDialog(
                context: context,
                title: 'Archive Product',
                content: 'Are you sure you want to archive "${widget.product!.name}"?',
              );
              if (confirm) {
                try {
                  await widget.fs.archiveProduct(widget.product!.id);
                  if (context.mounted) {
                    AppAlerts.showSuccess(context, 'Product archived successfully.');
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
          child: _loading
              ? const SizedBox(
                  width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Save'),
        ),
      ],
    );
  }
}

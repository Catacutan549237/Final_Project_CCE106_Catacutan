import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents one ingredient line in a product's recipe.
/// e.g. "1 hotdog" or "20ml marinade" per 1 unit of product sold.
class RecipeItem {
  final String ingredientId;
  final String ingredientName;
  final String unit;
  final double amountPerUnit; // amount of ingredient consumed per 1 product sold

  const RecipeItem({
    required this.ingredientId,
    required this.ingredientName,
    required this.unit,
    required this.amountPerUnit,
  });

  factory RecipeItem.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return RecipeItem(
      ingredientId: d['ingredient_id'] ?? '',
      ingredientName: d['ingredient_name'] ?? '',
      unit: d['unit'] ?? '',
      amountPerUnit: (d['amount_per_unit'] as num?)?.toDouble() ?? 1.0,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'ingredient_id': ingredientId,
        'ingredient_name': ingredientName,
        'unit': unit,
        'amount_per_unit': amountPerUnit,
      };
}

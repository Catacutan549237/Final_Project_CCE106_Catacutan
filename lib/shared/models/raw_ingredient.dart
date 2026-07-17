import 'package:cloud_firestore/cloud_firestore.dart';

class RawIngredient {
  final String id;
  final String name;
  final String unit;
  final double currentStock;
  final double lowStockThreshold;
  final bool archived;

  const RawIngredient({
    required this.id,
    required this.name,
    required this.unit,
    required this.currentStock,
    required this.lowStockThreshold,
    this.archived = false,
  });

  bool get isLow => currentStock <= lowStockThreshold;

  factory RawIngredient.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return RawIngredient(
      id: doc.id,
      name: d['ingredient_name'] ?? '',
      unit: d['unit_measure'] ?? '',
      currentStock: (d['current_stock'] as num?)?.toDouble() ?? 0.0,
      lowStockThreshold: (d['low_stock_threshold'] as num?)?.toDouble() ?? 10.0,
      archived: d['archived'] ?? false,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'ingredient_name': name,
        'unit_measure': unit,
        'current_stock': currentStock,
        'low_stock_threshold': lowStockThreshold,
        'archived': archived,
      };

  RawIngredient copyWith({double? currentStock, double? lowStockThreshold, bool? archived}) =>
      RawIngredient(
        id: id,
        name: name,
        unit: unit,
        currentStock: currentStock ?? this.currentStock,
        lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
        archived: archived ?? this.archived,
      );
}

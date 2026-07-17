import 'package:cloud_firestore/cloud_firestore.dart';

class FinishedStock {
  final String productId;
  final double currentQty;
  final double maxQty;
  final double lowStockThreshold;

  const FinishedStock({
    required this.productId,
    required this.currentQty,
    required this.maxQty,
    required this.lowStockThreshold,
  });

  bool get isLow => currentQty <= lowStockThreshold;
  double get stockPercent => maxQty > 0 ? (currentQty / maxQty).clamp(0.0, 1.0) : 0.0;

  factory FinishedStock.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return FinishedStock(
      productId: doc.id,
      currentQty: (d['current_qty'] as num?)?.toDouble() ?? 0.0,
      maxQty: (d['max_qty'] as num?)?.toDouble() ?? 50.0,
      lowStockThreshold: (d['low_stock_threshold'] as num?)?.toDouble() ?? 5.0,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'current_qty': currentQty,
        'max_qty': maxQty,
        'low_stock_threshold': lowStockThreshold,
      };
}

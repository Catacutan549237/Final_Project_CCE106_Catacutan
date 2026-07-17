import 'package:cloud_firestore/cloud_firestore.dart';

class StockLedgerEntry {
  final String id;
  final String refId;
  final double qtyChange;
  final String type; // 'raw_in' | 'finished_in' | 'sale_deduction'
  final String? ingredientId;
  final String? productId;
  final DateTime createdAt;
  final String encodedBy;

  const StockLedgerEntry({
    required this.id,
    required this.refId,
    required this.qtyChange,
    required this.type,
    this.ingredientId,
    this.productId,
    required this.createdAt,
    required this.encodedBy,
  });

  factory StockLedgerEntry.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return StockLedgerEntry(
      id: doc.id,
      refId: d['ref_id'] ?? '',
      qtyChange: (d['qty_change'] as num?)?.toDouble() ?? 0.0,
      type: d['type'] ?? '',
      ingredientId: d['ingredient_id'],
      productId: d['product_id'],
      createdAt: (d['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
      encodedBy: d['encoded_by'] ?? '',
    );
  }

  Map<String, dynamic> toFirestore() => {
        'ref_id': refId,
        'qty_change': qtyChange,
        'type': type,
        if (ingredientId != null) 'ingredient_id': ingredientId,
        if (productId != null) 'product_id': productId,
        'created_at': Timestamp.fromDate(createdAt),
        'encoded_by': encodedBy,
      };
}

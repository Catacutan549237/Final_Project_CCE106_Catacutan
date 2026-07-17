import 'package:cloud_firestore/cloud_firestore.dart';

class TransactionItem {
  final String id;
  final String transactionId;
  final String productId;
  final String productName;
  final int quantity;
  final double unitPrice;
  final double subtotal;

  const TransactionItem({
    required this.id,
    required this.transactionId,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    required this.subtotal,
  });

  factory TransactionItem.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return TransactionItem(
      id: doc.id,
      transactionId: d['transaction_id'] ?? '',
      productId: d['product_id'] ?? '',
      productName: d['product_name'] ?? '',
      quantity: (d['quantity'] as num?)?.toInt() ?? 1,
      unitPrice: (d['unit_price'] as num?)?.toDouble() ?? 0.0,
      subtotal: (d['subtotal'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'transaction_id': transactionId,
        'product_id': productId,
        'product_name': productName,
        'quantity': quantity,
        'unit_price': unitPrice,
        'subtotal': subtotal,
      };
}

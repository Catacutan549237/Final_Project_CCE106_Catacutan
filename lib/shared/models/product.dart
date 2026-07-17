import 'package:cloud_firestore/cloud_firestore.dart';

class Product {
  final String id;
  final String name;
  final String unit;
  final double price;
  final bool active;
  final String? imageUrl;
  final bool archived;

  const Product({
    required this.id,
    required this.name,
    required this.unit,
    required this.price,
    this.active = true,
    this.imageUrl,
    this.archived = false,
  });

  factory Product.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return Product(
      id: doc.id,
      name: d['product_name'] ?? '',
      unit: d['unit'] ?? 'pc',
      price: (d['price'] as num?)?.toDouble() ?? 0.0,
      active: d['active'] ?? true,
      imageUrl: d['image_url'] as String?,
      archived: d['archived'] ?? false,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'product_name': name,
        'unit': unit,
        'price': price,
        'active': active,
        'archived': archived,
        if (imageUrl != null) 'image_url': imageUrl,
      };
}

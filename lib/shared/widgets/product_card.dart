import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_theme.dart';
import '../models/product.dart';
import '../models/finished_stock.dart';

class ProductCard extends StatelessWidget {
  final Product product;
  final FinishedStock? stock;
  final VoidCallback onTap;

  const ProductCard({
    super.key,
    required this.product,
    this.stock,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final qty = stock?.currentQty ?? 0;
    final isAvailable = qty > 0;

    return GestureDetector(
      onTap: isAvailable ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          color: isAvailable ? AppColors.bg : AppColors.bgSubtle,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isAvailable ? AppColors.cardBorder : Colors.transparent,
          ),
          boxShadow: isAvailable
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  )
                ]
              : [],
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              product.imageUrl != null && product.imageUrl!.isNotEmpty
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: product.imageUrl!.startsWith('data:image')
                          ? Image.memory(
                              base64Decode(product.imageUrl!.split(',').last),
                              width: 80,
                              height: 80,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  _buildIconPlaceholder(isAvailable),
                            )
                          : Image.network(
                              product.imageUrl!,
                              width: 80,
                              height: 80,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  _buildIconPlaceholder(isAvailable),
                            ),
                    )
                  : _buildIconPlaceholder(isAvailable),
              const SizedBox(height: 10),
              Text(
                product.name,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isAvailable ? AppColors.textPrimary : AppColors.textSecondary,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                '₱${product.price.toStringAsFixed(2)}',
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: isAvailable ? AppColors.primaryGreen : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Stock: ${qty.toInt()}',
                style: GoogleFonts.inter(
                  fontSize: 10,
                  color: isAvailable ? AppColors.textSecondary : AppColors.statusLow,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIconPlaceholder(bool isAvailable) {
    return Container(
      width: 80,
      height: 80,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isAvailable
            ? AppColors.primaryGreen.withValues(alpha: 0.12)
            : AppColors.textSecondary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        Icons.local_fire_department_rounded,
        color: isAvailable ? AppColors.primaryGreen : AppColors.textSecondary,
        size: 40,
      ),
    );
  }
}

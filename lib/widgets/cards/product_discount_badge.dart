import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ProductDiscountBadge extends StatelessWidget {
  static final _percentageFormat = NumberFormat('0.##', 'en_IN');

  final double discountPercent;

  const ProductDiscountBadge({super.key, required this.discountPercent});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: screenWidth * 0.012,
        vertical: screenWidth * 0.006,
      ),
      decoration: BoxDecoration(
        color: Colors.red.shade500,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        "${_percentageFormat.format(discountPercent)}% off",
        style: TextStyle(
          color: Colors.white,
          fontSize: screenWidth < 360 ? 8 : 9,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

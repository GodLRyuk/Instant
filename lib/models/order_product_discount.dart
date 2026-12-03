class OrderProductDiscount {
  const OrderProductDiscount._(this.amount, this.percent, this.sellingSubtotal);

  final double amount;
  final double percent;
  final double? sellingSubtotal;

  String get label => 'Product discount (${percent.toStringAsFixed(2)}%)';

  static OrderProductDiscount? fromValidation(dynamic data) {
    if (data is! Map) return null;

    final amount = double.tryParse(data['product_discount_amount'].toString());
    final percent = double.tryParse(
      data['product_discount_percent'].toString(),
    );
    if (amount == null ||
        !amount.isFinite ||
        amount <= 0 ||
        percent == null ||
        !percent.isFinite ||
        percent < 0) {
      return null;
    }

    final sellingSubtotal = double.tryParse(
      data['selling_subtotal'].toString(),
    );
    return OrderProductDiscount._(
      amount,
      percent,
      sellingSubtotal != null &&
              sellingSubtotal.isFinite &&
              sellingSubtotal >= 0
          ? sellingSubtotal
          : null,
    );
  }
}

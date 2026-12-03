class Cart {
  final List<CartItem> items;
  final double cartTotal;

  Cart({required this.items, required this.cartTotal});

  factory Cart.fromJson(Map<String, dynamic> json) {
    return Cart(
      items: (json['items'] as List)
          .map((item) => CartItem.fromJson(item))
          .toList(),
      cartTotal: double.parse(json['cart_total'].toString()),
    );
  }
}

class CartItem {
  final int product_id;
  final String product;
  final int quantity;
  final int freeQty;
  final int addMoreForCombo;
  final double price;
  final double total; // ← was missing
  final int? totalStock;
  final String? image;

  final int? fulfilledQuantity;

  int get totalPieces => fulfilledQuantity ?? quantity + freeQty;
  bool get exceedsStock => totalStock != null && totalPieces > totalStock!;

  CartItem({
    required this.product_id,
    required this.product,
    required this.quantity,
    required this.price,
    required this.total,
    required this.totalStock,
    this.image,
    this.freeQty = 0,
    this.fulfilledQuantity,
    this.addMoreForCombo = 0,
  });

  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      product_id: json['product_id'],
      product: json['product'],
      quantity: json['quantity'],
      freeQty: json['free_qty'] as int? ?? 0,
      fulfilledQuantity: json['total_pieces'] as int?,
      addMoreForCombo: json['add_more_for_combo'] as int? ?? 0,
      price: double.parse(json['price'].toString()),
      total: double.parse(json['total'].toString()),
      totalStock: int.tryParse(json['total_stock'].toString()),
      image: json['image'],
    );
  }
}

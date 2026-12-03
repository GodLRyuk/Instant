class ProductModel {
  final int id;
  final String name;
  final String image;
  final double price;
  final double? mrp;
  final double unit_size;
  final String? description;
  final int? categoryId;
  final String? unit_name;
  final double discount_percent;
  final double discounted_price;
  final int? stock;
  final Map<String, dynamic>? combo;

  double get originalPrice => mrp ?? price;

  bool get hasDiscount => originalPrice > price;

  double get savings => hasDiscount ? originalPrice - price : 0.0;

  double get discountPercent => hasDiscount ? savings / originalPrice * 100 : 0.0;

  String? get comboLabel {
    final offer = combo;
    if (offer == null) return null;
    final pieces = (offer['buy_qty'] as int) + (offer['free_qty'] as int);
    final price = offer['price'].toString().replaceFirst(RegExp(r'\.00$'), '');
    return '$pieces pieces for ₹$price';
  }

  ProductModel({
    required this.id,
    required this.name,
    required this.image,
    required this.price,
    this.mrp,
    this.description,
    this.categoryId,
    required this.unit_size,
    required this.unit_name,
    required this.discount_percent,
    required this.discounted_price,
    required this.stock,
    this.combo,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      combo: json['is_combo'] == true && json['combo'] is Map
          ? Map<String, dynamic>.from(json['combo'] as Map)
          : null,
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      image: json['image'] ?? '',
      price:
          double.tryParse(
            (json['selling_price'] ?? json['price'])?.toString() ?? '0',
          ) ??
          0.0,
      mrp: double.tryParse(json['price']?.toString() ?? ''),
      unit_size: double.tryParse(json['unit_size']?.toString() ?? '0') ?? 0.0,
      description: json['description'],
      categoryId: json['category'],
      unit_name: json['unit_name'] ?? '',
      discount_percent:
          double.tryParse(json['discount_percent']?.toString() ?? '0') ?? 0.0,
      discounted_price:
          double.tryParse(
            (json['discounted_price'] ?? json['selling_price'] ?? json['price'])
                    ?.toString() ??
                '0',
          ) ??
          0.0,
      stock: json['stock'] != null ? int.tryParse(json['stock'].toString()) : 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "id": id,
      "name": name,
      "image": image,
      "price": mrp ?? price,
      if (mrp != null) "selling_price": price,
      "description": description,
      "category": categoryId,
      "unit_size": unit_size,
      "unit_name": unit_name,
      "stock": stock,
      "is_combo": combo != null,
      "combo": combo,
    };
  }
}

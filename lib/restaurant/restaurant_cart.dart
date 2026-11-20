import 'package:flutter/foundation.dart';
import '../models/restaurant_models.dart';

class CartLine {
  CartLine(this.item, this.qty, [Iterable<MenuAddonOption> addons = const []])
    : addons = List.unmodifiable(addons);

  final MenuItem item;
  final List<MenuAddonOption> addons;
  final int qty;

  List<int> get addonOptionIds =>
      addons.map((option) => option.id).toList()..sort();
  double get unitPrice =>
      addons.fold(item.price, (sum, option) => sum + option.price);

  String get key => keyFor(item.id, addonOptionIds);

  static String keyFor(int itemId, List<int> sortedOptionIds) =>
      '$itemId:${sortedOptionIds.join(',')}';
}

class RestaurantCart extends ChangeNotifier {
  Restaurant? _restaurant;
  final Map<String, CartLine> _lines = {};

  Restaurant? get restaurant => _restaurant;
  List<CartLine> get lines => _lines.values.toList();
  bool get isEmpty => _lines.isEmpty;
  int get itemCount => _lines.values.fold(0, (sum, line) => sum + line.qty);
  double get itemSubtotal =>
      _lines.values.fold(0, (sum, line) => sum + line.unitPrice * line.qty);

  CartLine? plainLine(int itemId) => _lines[CartLine.keyFor(itemId, const [])];

  /// The caller should ask the user first if the cart holds another restaurant.
  void add(
    Restaurant restaurant,
    MenuItem item, {
    List<MenuAddonOption> addons = const [],
  }) {
    if (_restaurant?.id != restaurant.id) {
      _lines.clear();
      _restaurant = restaurant;
    }
    final line = CartLine(item, 1, addons);
    final existing = _lines[line.key];
    _lines[line.key] = existing == null
        ? line
        : CartLine(item, existing.qty + 1, addons);
    notifyListeners();
  }

  void increment(CartLine line) => _changeQuantity(line.key, 1);

  void decrement(CartLine line) => _changeQuantity(line.key, -1);

  void _changeQuantity(String key, int delta) {
    final line = _lines[key];
    if (line == null) return;
    final quantity = line.qty + delta;
    if (quantity == 0) {
      _lines.remove(key);
    } else {
      _lines[key] = CartLine(line.item, quantity, line.addons);
    }
    if (_lines.isEmpty) _restaurant = null;
    notifyListeners();
  }

  void clear() {
    _lines.clear();
    _restaurant = null;
    notifyListeners();
  }
}

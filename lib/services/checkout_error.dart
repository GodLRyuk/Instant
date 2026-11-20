import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:instant_delivery/controllers/cart_controller.dart';

dynamic checkoutClientErrorData(DioException error) {
  final status = error.response?.statusCode;
  return status != null && status >= 400 && status < 500
      ? error.response?.data
      : null;
}

String? checkoutApiMessage(dynamic data) {
  if (data is Map) {
    for (final key in [
      'error',
      'message',
      'detail',
      'non_field_errors',
      'items',
      'stock',
      'unavailable_items',
      'product',
      'quantity',
      'location',
      'pincode',
      'address',
      'address_id',
      'coupon_code',
      'payment',
    ]) {
      final message = checkoutApiMessage(data[key]);
      if (message != null) return message;
    }
  }
  if (data is List) {
    for (final entry in data) {
      final message = checkoutApiMessage(entry);
      if (message != null) return message;
    }
  }
  if (data is String) {
    final message = data.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (message.isNotEmpty &&
        message.length <= 240 &&
        !message.contains(RegExp(r'[<>{}]'))) {
      return message;
    }
  }
  return null;
}

Future<bool> refreshCartAfterStockError(dynamic data) async {
  final message = checkoutApiMessage(data);
  final code = data is Map ? data['code']?.toString().toLowerCase() : null;
  final stockUnavailable =
      code == 'insufficient_stock' ||
      (message != null &&
          RegExp(
            r'insufficient stock|out of stock|not enough stock|only .* available',
            caseSensitive: false,
          ).hasMatch(message));
  if (stockUnavailable && Get.isRegistered<CartController>()) {
    try {
      await Get.find<CartController>().fetchCart();
    } catch (_) {
      // Keep the original checkout error if the cart refresh also fails.
    }
  }
  return stockUnavailable;
}

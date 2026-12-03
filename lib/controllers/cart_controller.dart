import 'package:instant_delivery/widgets/app_snackbar.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:instant_delivery/models/cart_model.dart';
import 'package:instant_delivery/services/api_service.dart';
import 'package:instant_delivery/services/checkout_error.dart';

class CartController extends GetxController {
  var isLoading = false.obs;
  var total = 0.0.obs;
  var cartList = <Cart>[].obs;
  var cart = Rxn<Cart>();
  var cartItems = [].obs;
  var isUpdating = false.obs;
  final isMutating = false.obs;
  final stockLimitedProducts = <int>{}.obs;
  final ApiService _apiService = ApiService();

  /// Add product to cart.
  /// Returns [true] on success (HTTP 200), [false] on any failure.
  Future<bool> addToCart(int productId, int quantity) async {
    if (isMutating.value) return false;
    isMutating.value = true;
    isLoading.value = true;
    try {
      final data = await _apiService.addToCart(productId, quantity);

      if (isStockError(data.data)) {
        stockLimitedProducts.add(productId);
        return false;
      }
      if (data.statusCode == 200) {
        stockLimitedProducts.remove(productId);
        AppSnackbar.show(
          "Success",
          data.data["message"] ?? "Added to cart",
          backgroundColor: Colors.green.shade600,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(10),
          borderRadius: 8,
          duration: const Duration(seconds: 2),
        );
        return true; // ✅ success
      } else {
        AppSnackbar.show(
          "Oops",
          data.data['error'] ?? "Failed to add to cart",
          backgroundColor: Colors.red.shade600,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(10),
          borderRadius: 8,
          duration: const Duration(seconds: 2),
        );
        return false; // ❌ non-200 status
      }
    } on DioException catch (e) {
      final data = checkoutClientErrorData(e);
      if (isStockError(data)) {
        stockLimitedProducts.add(productId);
        return false;
      }
      final errorMessage = checkoutApiMessage(data) ?? "Failed to add to cart";

      AppSnackbar.show(
        "Error",
        errorMessage,
        backgroundColor: Colors.red.shade600,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(10),
        borderRadius: 8,
        duration: const Duration(seconds: 2),
      );
      return false; // ❌ exception
    } finally {
      isLoading.value = false;
      isMutating.value = false;
    }
  }

  Future<void> fetchCart() async {
    try {
      isLoading.value = true;
      final data = await _apiService.getCartItems();
      cart.value = data;
      cartItems.value = data.items;
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> removeFromCart(int productId) async {
    if (isMutating.value) return false;
    isMutating.value = true;
    try {
      await ApiService().removeCartItems(productId);
      stockLimitedProducts.remove(productId);
      cartItems.removeWhere((item) => item.product_id == productId);
      await fetchCart();
      return true;
    } catch (e) {
      return false;
    } finally {
      isMutating.value = false;
    }
  }

  Future<bool> updateQuantity(int productId, int quantity) async {
    if (isMutating.value) return false;
    final item = cartItems
        .whereType<CartItem>()
        .where((item) => item.product_id == productId)
        .firstOrNull;
    final stock = item?.totalStock;
    if (item != null &&
        stock != null &&
        quantity > item.quantity &&
        quantity > stock) {
      stockLimitedProducts.add(productId);
      return false;
    }

    isMutating.value = true;
    try {
      isUpdating.value = true;
      final response = await ApiService().UpdateCartItems(productId, quantity);
      if (isStockError(response?.data)) {
        stockLimitedProducts.add(productId);
        await refreshCartAfterStockError(response.data);
        return false;
      }
      await Future.delayed(const Duration(seconds: 2));
      if (response != null && response.statusCode == 200) {
        await fetchCart();
        stockLimitedProducts.remove(productId);
        return true;
      } else {
        AppSnackbar.show("Error", "Failed to update cart");
        return false;
      }
    } on DioException catch (e) {
      final data = checkoutClientErrorData(e);
      if (isStockError(data)) {
        stockLimitedProducts.add(productId);
        await refreshCartAfterStockError(data);
        return false;
      }
      AppSnackbar.show(
        "Error",
        checkoutApiMessage(data) ?? "Failed to update cart",
        snackPosition: SnackPosition.BOTTOM,
      );
      return false;
    } catch (_) {
      AppSnackbar.show("Error", "Failed to update cart");
      return false;
    } finally {
      isUpdating.value = false;
      isMutating.value = false;
    }
  }
}

import 'package:instant_delivery/widgets/app_snackbar.dart';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:instant_delivery/controllers/cart_controller.dart';
import 'package:instant_delivery/services/log_service.dart';
import '../models/bundle_model.dart';
import '../services/api_service.dart';

class BundleController extends GetxController {
  final ApiService _apiService = ApiService();
  var bundleList = <BundleModel>[].obs;
  var isLoading = false.obs;
  final isAdding = false.obs;
  final bool loadOnInit;
  bool _bundlesLoaded = false;

  BundleController({this.loadOnInit = true});

  @override
  void onInit() {
    if (loadOnInit) fetchBundles();
    super.onInit();
  }

  Future<void> fetchBundles({bool forceRefresh = false}) async {
    if (isLoading.value || (_bundlesLoaded && !forceRefresh)) return;
    try {
      isLoading(true);
      final response = await _apiService.getBundles();
      bundleList.value = response.map((e) => BundleModel.fromJson(e)).toList();
      _bundlesLoaded = true;
    } catch (e) {
      bundleList.clear();
      _bundlesLoaded = true;
      print("Bundles Error: $e");
    } finally {
      isLoading(false);
    }
  }

  Future<bool> addBundleToCart(BundleModel bundle) async {
    final cart = Get.isRegistered<CartController>()
        ? Get.find<CartController>()
        : null;
    if (isAdding.value || cart?.isMutating.value == true) return false;
    isAdding.value = true;
    cart?.isMutating.value = true;
    try {
      await Future.wait(
        bundle.products.map((product) => _apiService.addToCart(product.id, 1)),
      );

      if (cart != null) {
        try {
          await cart.fetchCart();
        } catch (error) {
          LogService.e('Cart refresh failed after adding bundle', error: error);
        }
      }
      AppSnackbar.show(
        'Added to Cart',
        '${bundle.name} products added successfully!',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green,
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
      return true;
    } catch (e) {
      AppSnackbar.show(
        'Error',
        'Failed to add bundle: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return false;
    } finally {
      cart?.isMutating.value = false;
      isAdding.value = false;
    }
  }
}

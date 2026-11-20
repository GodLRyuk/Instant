import 'package:instant_delivery/widgets/app_snackbar.dart';
import 'package:get/get.dart';
import 'package:instant_delivery/models/product_model.dart';
import 'package:instant_delivery/services/api_service.dart';
import 'package:instant_delivery/controllers/auth_controller.dart';

class WishlistController extends GetxController {
  final RxList<ProductModel> items = <ProductModel>[].obs;
  final RxBool isLoading = false.obs;
  final _updating = <int>{}.obs;

  bool isUpdating(int productId) => _updating.contains(productId);

  static final ApiService _api = ApiService();
  @override
  void onInit() {
    super.onInit();
    if (AuthController.instance.isLoggedIn.value) {
      _loadWishlist();
    }
  }

  Future<void> _loadWishlist() async {
    try {
      items.assignAll(await fetchWishlist());
    } catch (e) {
      print("Wishlist Error: $e");
    }
  }

  static Future<List<ProductModel>> fetchWishlist() async {
    final data = await _api.getWishlist();
    return data
        .map((e) => ProductModel.fromJson(e['product'] as Map<String, dynamic>))
        .toList();
  }

  bool isWishlisted(int productId) {
    return items.any((p) => p.id == productId);
  }

  Future<void> toggle(ProductModel product) async {
    if (!AuthController.instance.isLoggedIn.value) {
      return;
    }

    if (!_updating.add(product.id)) return;
    final wasSaved = isWishlisted(product.id);
    try {
      if (wasSaved) {
        items.removeWhere((p) => p.id == product.id);
      } else {
        items.add(product);
      }
      final success = wasSaved
          ? await _api.removeFromWishlist(product.id)
          : await _api.addToWishlist(product.id);
      if (!success) throw StateError('Wishlist update failed');
      AppSnackbar.show(
        wasSaved ? 'Removed' : 'Saved',
        wasSaved
            ? '${product.name} removed from wishlist'
            : '${product.name} added to wishlist',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (_) {
      if (wasSaved) {
        items.add(product);
      } else {
        items.removeWhere((p) => p.id == product.id);
      }
      AppSnackbar.show('Error', 'Could not update wishlist');
    } finally {
      _updating.remove(product.id);
    }
  }
}

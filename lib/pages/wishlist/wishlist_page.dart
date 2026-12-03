import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:instant_delivery/controllers/cart_controller.dart';
import 'package:instant_delivery/controllers/product_controller.dart';
import 'package:instant_delivery/controllers/wishlist_controller.dart';
import 'package:instant_delivery/models/product_model.dart';
import 'package:instant_delivery/pages/product/product_details_page.dart';
import 'package:instant_delivery/widgets/app_snackbar.dart';
import 'package:instant_delivery/widgets/cards/product_discount_badge.dart';
import 'package:instant_delivery/widgets/navigation/custom_app_bar.dart';
import 'package:intl/intl.dart';

const _green = Color(0xFF2E7D32);
const _mint = Color(0xFFE8F5E9);
const _ink = Color(0xFF19231C);
const _muted = Color(0xFF5B665E);

class WishlistPage extends StatelessWidget {
  final wishlistController = Get.put(WishlistController());
  final cartController = Get.put(CartController());

  WishlistPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7F4),
      appBar: const CustomAppBar(title: 'Instant', isTransparent: false),
      body: Obx(() {
        final products = wishlistController.items.toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFDDF4E4), Color(0xFFF0F7E5)],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Wishlist',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'All the things you love, in one place.',
                    style: TextStyle(color: _muted, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              margin: EdgeInsets.zero,
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: Color(0xFFE6ECE6)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const CircleAvatar(
                          backgroundColor: _mint,
                          foregroundColor: _green,
                          child: Icon(Icons.favorite_border_rounded),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Saved items',
                                style: TextStyle(
                                  color: _ink,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '${products.length} ${products.length == 1 ? 'item' : 'items'}',
                                style: const TextStyle(color: _muted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (products.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Text(
                          'Tap the heart on a product to save it here.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: _muted),
                        ),
                      ),
                    for (final product in products) ...[
                      const Divider(height: 16, color: Color(0xFFE6ECE6)),
                      _WishlistItem(
                        key: ValueKey(product.id),
                        product: product,
                        wishlistController: wishlistController,
                        cartController: cartController,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}

class _WishlistItem extends StatelessWidget {
  static final _priceFormat = NumberFormat('0.##', 'en_IN');

  final ProductModel product;
  final WishlistController wishlistController;
  final CartController cartController;

  const _WishlistItem({
    super.key,
    required this.product,
    required this.wishlistController,
    required this.cartController,
  });

  void _openProduct() {
    Get.to(
      () => ProductDetailsPage(product: product),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => ProductController(loadOnInit: false));
      }),
    );
  }

  Future<void> _addToCart() async {
    if (await cartController.addToCart(product.id, 1)) {
      await cartController.fetchCart();
    } else if (cartController.stockLimitedProducts.contains(product.id)) {
      AppSnackbar.show(
        'Stock limit',
        'No more units of this item can be added.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final imageSize = MediaQuery.sizeOf(context).width < 360 ? 64.0 : 84.0;
    final outOfStock = product.stock == 0;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: _openProduct,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: imageSize,
            height: imageSize,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F7F4),
              borderRadius: BorderRadius.circular(12),
            ),
            child: CachedNetworkImage(
              imageUrl: product.image,
              fit: BoxFit.contain,
              errorWidget: (_, _, _) =>
                  const Icon(Icons.image_not_supported_outlined, color: _muted),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: _openProduct,
                child: Text(
                  product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 5),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '₹${_priceFormat.format(product.price)}',
                    style: const TextStyle(
                      color: _ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (product.hasDiscount) ...[
                    Text(
                      '₹${_priceFormat.format(product.originalPrice)}',
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 11,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                    ProductDiscountBadge(
                      discountPercent: product.discountPercent,
                    ),
                  ],
                ],
              ),
              Obx(
                () => TextButton.icon(
                  style: TextButton.styleFrom(
                    backgroundColor: _mint,
                    foregroundColor: _green,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    minimumSize: const Size(0, 32),
                  ),
                  onPressed: cartController.isMutating.value || outOfStock
                      ? null
                      : _addToCart,
                  icon: const Icon(Icons.add_shopping_cart_outlined, size: 15),
                  label: Text(
                    outOfStock ? 'Out of stock' : 'Add to cart',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ),
            ],
          ),
        ),
        Obx(
          () => PopupMenuButton<String>(
            tooltip: 'Wishlist item options',
            enabled: !wishlistController.isUpdating(product.id),
            icon: const Icon(Icons.more_horiz, color: _muted),
            constraints: const BoxConstraints(minWidth: 170),
            onSelected: (_) => wishlistController.toggle(product),
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'remove',
                child: Text('Remove from wishlist'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';

import '../models/restaurant_models.dart';
import '../models/restaurant_module.dart';
import '../services/restaurant_api.dart';
import '../widgets/delivery_otp_card.dart';
import '../widgets/restaurant_widgets.dart';
import '../widgets/skeleton_loader.dart';

class RestaurantOrdersPage extends StatefulWidget {
  const RestaurantOrdersPage({super.key, this.showHeader = true});

  final bool showHeader;

  @override
  State<RestaurantOrdersPage> createState() => _RestaurantOrdersPageState();
}

class _RestaurantOrdersPageState extends State<RestaurantOrdersPage> {
  List<PlacedOrder> _orders = const [];
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    if (_loading || !mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final orders = await RestaurantModule.api.myOrders();
      if (!mounted) return;
      orders.sort((a, b) {
        final aDate = a.createdAt;
        final bDate = b.createdAt;
        if (aDate == null) return bDate == null ? 0 : 1;
        if (bDate == null) return -1;
        return bDate.compareTo(aDate);
      });
      setState(() => _orders = orders);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error is RestaurantApiException
            ? error.message
            : 'Could not load restaurant orders.';
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RColors.bg,
      body: Column(
        children: [
          if (widget.showHeader)
            const RestaurantHeader(title: 'Restaurant orders'),
          Expanded(
            child: _loading && _orders.isEmpty
                ? const OrderListSkeleton()
                : _error != null && _orders.isEmpty
                ? _OrdersError(message: _error!, onRetry: _loadOrders)
                : RefreshIndicator(
                    onRefresh: _loadOrders,
                    child: _orders.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: const [
                              SizedBox(height: 140),
                              Icon(
                                Icons.receipt_long_outlined,
                                size: 56,
                                color: RColors.muted,
                              ),
                              SizedBox(height: 14),
                              Center(
                                child: Text(
                                  'No restaurant orders yet',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              SizedBox(height: 6),
                              Center(
                                child: Text(
                                  'Your restaurant orders will appear here.',
                                  style: TextStyle(color: RColors.muted),
                                ),
                              ),
                            ],
                          )
                        : ListView.separated(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.all(16),
                            itemCount: _orders.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) =>
                                _RestaurantOrderCard(order: _orders[index]),
                          ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _RestaurantOrderCard extends StatelessWidget {
  const _RestaurantOrderCard({required this.order});

  final PlacedOrder order;

  static const _progressStages = [
    'Placed',
    'Accepted',
    'Preparing',
    'Ready',
    'On way',
    'Delivered',
  ];

  int? _progressIndex(String status) {
    switch (status.toLowerCase().replaceAll(' ', '_')) {
      case 'placed':
      case 'pending':
        return 0;
      case 'confirmed':
      case 'accepted':
        return 1;
      case 'preparing':
        return 2;
      case 'ready':
        return 3;
      case 'out_for_delivery':
      case 'shipped':
        return 4;
      case 'delivered':
      case 'completed':
        return 5;
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = order.statusLabel.isNotEmpty
        ? order.statusLabel
        : order.status;
    final progressIndex = _progressIndex(order.status);
    final isCancelled = {
      'cancelled',
      'canceled',
      'rejected',
      'failed',
    }.contains(order.status.toLowerCase());
    final createdAt = order.createdAt?.toLocal();
    final dateText = createdAt == null
        ? null
        : '${createdAt.day.toString().padLeft(2, '0')}/'
              '${createdAt.month.toString().padLeft(2, '0')}/'
              '${createdAt.year} · '
              '${createdAt.hour.toString().padLeft(2, '0')}:'
              '${createdAt.minute.toString().padLeft(2, '0')}';

    final itemCount = order.items.fold(0, (sum, item) => sum + item.quantity);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE1E5E1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  dateText ?? '',
                  style: const TextStyle(fontSize: 12, color: RColors.muted),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isCancelled
                        ? const Color(0xFFFCEEEE)
                        : const Color(0xFFEAF6EE),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    status,
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      color: isCancelled ? RColors.red : RColors.darkGreen,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 22),
          ExpansionTile(
            key: PageStorageKey('restaurant-order-${order.id}'),
            initiallyExpanded: true,
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(top: 8),
            shape: const Border(),
            collapsedShape: const Border(),
            leading: _OrderThumbnail(
              imageUrl: order.restaurantImageUrl,
              size: 52,
              icon: Icons.storefront_outlined,
            ),
            title: Text(
              order.restaurantName,
              style: const TextStyle(
                color: RColors.text,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            subtitle: Text(
              'Order ${order.orderNumber} · $itemCount ${itemCount == 1 ? 'item' : 'items'}',
              style: const TextStyle(fontSize: 12, color: RColors.muted),
            ),
            children: [
              if (order.items.isEmpty)
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Order items unavailable'),
                ),
              for (final item in order.items) _HistoryItemRow(item: item),
            ],
          ),
          if (progressIndex != null) ...[
            const SizedBox(height: 18),
            _OrderProgress(
              currentIndex: progressIndex,
              stages: _progressStages,
            ),
          ] else if (isCancelled) ...[
            const SizedBox(height: 14),
            const Text(
              'This order was cancelled.',
              style: TextStyle(
                color: RColors.red,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          if (order.deliveryOtp != null &&
              order.deliveryOtp!.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            DeliveryOtpCard(otp: order.deliveryOtp!.trim()),
          ],
          const Divider(height: 22),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${order.paymentMethod.toUpperCase()} · ${order.paymentStatus}',
                  style: const TextStyle(fontSize: 12, color: RColors.muted),
                ),
              ),
              Text(
                'Total ${rupees(order.total)}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: RColors.darkGreen,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HistoryItemRow extends StatelessWidget {
  const _HistoryItemRow({required this.item});

  final RestaurantOrderLine item;

  @override
  Widget build(BuildContext context) {
    final total = item.lineTotal;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _OrderThumbnail(
            imageUrl: item.imageUrl,
            size: 42,
            icon: Icons.restaurant_outlined,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${item.quantity} × ${item.name}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                for (final addon in item.addons)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      '${addon.name} (+${rupees(addon.unitPrice)} per item)',
                      style: const TextStyle(
                        color: RColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (total != null) ...[
            const SizedBox(width: 8),
            Text(
              rupees(total),
              style: const TextStyle(
                color: RColors.darkGreen,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _OrderThumbnail extends StatelessWidget {
  const _OrderThumbnail({
    required this.imageUrl,
    required this.size,
    required this.icon,
  });

  final String? imageUrl;
  final double size;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(
      color: const Color(0xFFEAF6EE),
      child: Icon(icon, size: 22, color: RColors.green),
    );
    final url = imageUrl;
    return SizedBox.square(
      dimension: size,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: url == null || url.isEmpty
            ? placeholder
            : Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => placeholder,
              ),
      ),
    );
  }
}

class _OrderProgress extends StatelessWidget {
  const _OrderProgress({required this.currentIndex, required this.stages});

  final int currentIndex;
  final List<String> stages;

  @override
  Widget build(BuildContext context) {
    final progress = currentIndex / (stages.length - 1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Order progress · ${stages[currentIndex]}',
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 9),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            backgroundColor: const Color(0xFFE7EAE8),
            color: RColors.green,
          ),
        ),
        const SizedBox(height: 7),
        Row(
          children: [
            for (var index = 0; index < stages.length; index++)
              Expanded(
                child: Text(
                  stages[index],
                  textAlign: index == 0
                      ? TextAlign.left
                      : index == stages.length - 1
                      ? TextAlign.right
                      : TextAlign.center,
                  style: TextStyle(
                    color: index <= currentIndex
                        ? RColors.darkGreen
                        : RColors.muted,
                    fontSize: 9,
                    fontWeight: index == currentIndex
                        ? FontWeight.w800
                        : FontWeight.w500,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _OrdersError extends StatelessWidget {
  const _OrdersError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 44, color: RColors.muted),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}

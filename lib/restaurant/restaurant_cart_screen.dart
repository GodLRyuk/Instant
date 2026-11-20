import 'package:flutter/material.dart';
import 'restaurant_cart.dart';
import '../models/restaurant_models.dart';
import '../services/restaurant_api.dart';
import '../widgets/restaurant_widgets.dart';

enum PaymentMethod { online, cod }

/// Screen 4: cart, bill and place order.
class RestaurantCartScreen extends StatefulWidget {
  const RestaurantCartScreen({
    super.key,
    required this.cart,
    required this.addressLabel,
    required this.addressText,
    required this.deliveryChargeLoading,
    required this.servingArea,
    this.deliveryMessage,
    required this.quote,
    required this.quoteLoading,
    this.quoteError,
    required this.onRetryQuote,
    required this.onPlaceOrder,
    this.onChangeAddress,
    this.onBack,
  });

  final RestaurantCart cart;
  final String addressLabel; // e.g. "Home"
  final String addressText;
  final bool deliveryChargeLoading;
  final bool servingArea;
  final String? deliveryMessage;
  final BillQuote? quote;
  final bool quoteLoading;
  final String? quoteError;
  final VoidCallback onRetryQuote;
  final VoidCallback? onChangeAddress;
  final VoidCallback? onBack;

  /// Call your order API here (and open Cashfree when PaymentMethod.online).
  /// Clear the cart and navigate yourself when it succeeds.
  final Future<void> Function(PaymentMethod method) onPlaceOrder;

  @override
  State<RestaurantCartScreen> createState() => _RestaurantCartScreenState();
}

class _RestaurantCartScreenState extends State<RestaurantCartScreen> {
  static const _cardColor = Color(0xFFF5F5F2);

  PaymentMethod _payment = PaymentMethod.online;
  bool _placing = false;

  Future<void> _place(PaymentMethod method) async {
    if (_placing) return;
    setState(() => _placing = true);
    try {
      await widget.onPlaceOrder(method);
    } finally {
      if (mounted) setState(() => _placing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: ListenableBuilder(
        listenable: widget.cart,
        builder: (context, _) {
          final cart = widget.cart;
          if (cart.isEmpty) {
            return Column(
              children: [
                RestaurantHeader(title: 'Your order', onBack: widget.onBack),
                const Expanded(
                  child: Center(child: Text('Your cart is empty')),
                ),
              ],
            );
          }
          final r = cart.restaurant!;
          final bill = widget.quote;
          final bool codAvailable = bill != null && bill.total <= 150;
          final payment = codAvailable ? _payment : PaymentMethod.online;
          return Column(
            children: [
              RestaurantHeader(
                title: 'Your order',
                subtitle: '${r.name} · ${r.etaText}',
                onBack: widget.onBack,
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  children: [
                    _deliveryLocation(),
                    const SizedBox(height: 24),
                    for (final line in cart.lines)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _card(child: _lineRow(cart, line)),
                      ),
                    const SizedBox(height: 8),
                    _card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Bill details',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (bill != null) ...[
                            _billRow('Item total', rupees(bill.itemTotal)),
                            if (bill.discount > 0)
                              _billRow(
                                r.offerCode?.isNotEmpty == true
                                    ? 'Discount (${r.offerCode})'
                                    : 'Restaurant discount',
                                '−${rupees(bill.discount)}',
                                valueColor: RColors.red,
                              ),
                            _billRow(
                              'Delivery fee',
                              bill.deliveryFee == 0
                                  ? 'Free'
                                  : rupees(bill.deliveryFee),
                            ),
                            if (bill.packaging > 0)
                              _billRow('Packaging', rupees(bill.packaging)),
                            const Divider(height: 18),
                            _billRow('To pay', rupees(bill.total), bold: true),
                            _billRow(
                              'Includes GST (5%)',
                              rupees(bill.gst),
                              valueColor: RColors.muted,
                            ),
                          ] else if (widget.deliveryChargeLoading ||
                              widget.quoteLoading)
                            const Text('Calculating your total…')
                          else if (widget.quoteError != null) ...[
                            Text(
                              widget.quoteError!,
                              style: const TextStyle(color: RColors.red),
                            ),
                            TextButton(
                              onPressed: widget.onRetryQuote,
                              child: const Text('Retry'),
                            ),
                          ] else
                            Text(
                              widget.deliveryMessage ??
                                  'Delivery is unavailable at this address.',
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Payment method',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        PillChip(
                          label: 'UPI / Card',
                          selected: payment == PaymentMethod.online,
                          onTap: () =>
                              setState(() => _payment = PaymentMethod.online),
                        ),
                        if (codAvailable)
                          PillChip(
                            label: 'Cash on delivery',
                            selected: payment == PaymentMethod.cod,
                            onTap: () =>
                                setState(() => _payment = PaymentMethod.cod),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: Color(0xFFEAEAE6))),
                ),
                padding: EdgeInsets.fromLTRB(
                  16,
                  12,
                  16,
                  16 + MediaQuery.of(context).padding.bottom,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed:
                            _placing ||
                                bill == null ||
                                !r.isOpen ||
                                widget.deliveryChargeLoading ||
                                !widget.servingArea
                            ? null
                            : () => _place(payment),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: RColors.green,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: _placing
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                r.isOpen
                                    ? bill == null
                                          ? 'Place order'
                                          : 'Place order · ${rupees(bill.total)}'
                                    : 'Restaurant is closed',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _deliveryLocation() => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Delivery location',
              style: TextStyle(color: RColors.muted),
            ),
            const SizedBox(height: 4),
            Text(
              widget.addressLabel,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 2),
            Text(
              widget.addressText,
              style: const TextStyle(color: RColors.muted, fontSize: 12),
            ),
          ],
        ),
      ),
      const SizedBox(width: 12),
      OutlinedButton(
        onPressed: _placing ? null : widget.onChangeAddress,
        style: OutlinedButton.styleFrom(
          foregroundColor: RColors.text,
          side: const BorderSide(color: Color(0xFFE4E4DF)),
          shape: const StadiumBorder(),
        ),
        child: const Text('Change location'),
      ),
    ],
  );

  Widget _card({required Widget child}) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: _cardColor,
      borderRadius: BorderRadius.circular(20),
    ),
    child: child,
  );

  Widget _lineRow(RestaurantCart cart, CartLine line) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox.square(
              dimension: 72,
              child: line.item.imageUrl?.isNotEmpty == true
                  ? FoodImage(
                      url: line.item.imageUrl,
                      label: '',
                      color: const Color(0xFFE7EBE1),
                    )
                  : const ColoredBox(
                      color: Color(0xFFE7EBE1),
                      child: Icon(
                        Icons.restaurant_rounded,
                        color: RColors.darkGreen,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  line.item.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    Text(
                      rupees(line.unitPrice),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    QtyStepper(
                      filled: false,
                      qty: line.qty,
                      onMinus: _placing ? null : () => cart.decrement(line),
                      onPlus: _placing ? null : () => cart.increment(line),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      if (line.addons.isNotEmpty) ...[
        const SizedBox(height: 10),
        _addonDetails(line),
      ],
    ],
  );

  Widget _addonDetails(CartLine line) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF6EE),
      border: Border.all(color: const Color(0xFFF2DCCD)),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.add_circle_outline, size: 16, color: Color(0xFFB84411)),
            SizedBox(width: 6),
            Text(
              'Selected add-ons',
              style: TextStyle(
                color: Color(0xFFB84411),
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        _billRow('Base price', rupees(line.item.price)),
        for (final addon in line.addons)
          _billRow(addon.name, '+${rupees(addon.price)}'),
        const Divider(height: 14, color: Color(0xFFF2DCCD)),
        _billRow('Per item with add-ons', rupees(line.unitPrice)),
      ],
    ),
  );

  Widget _billRow(
    String label,
    String value, {
    bool bold = false,
    Color? valueColor,
  }) {
    final style = TextStyle(
      fontSize: bold ? 16 : 14,
      fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
      color: valueColor ?? (bold ? RColors.text : const Color(0xFF444444)),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(label, style: style)),
          const SizedBox(width: 12),
          Text(value, style: style, textAlign: TextAlign.right),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:instant_delivery/controllers/payment_controller.dart';
import 'package:instant_delivery/widgets/navigation/custom_app_bar.dart';
import 'package:instant_delivery/widgets/grocery_checkout_status.dart';

class PaymentPage extends StatefulWidget {
  final double totalAmount;
  final List items;
  final dynamic address;
  final String? couponCode;
  final String? currentLat;
  final String? currentLng;
  final String deliveryType;
  final String? scheduledDate;
  final String? scheduledSlotStart;
  final String? scheduledSlotEnd;

  const PaymentPage({
    super.key,
    required this.totalAmount,
    required this.items,
    required this.address,
    this.couponCode,
    this.currentLat,
    this.currentLng,
    this.deliveryType = 'ASAP',
    this.scheduledDate,
    this.scheduledSlotStart,
    this.scheduledSlotEnd,
  });

  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> {
  String selectedPayment = "Cashfree";
  final paymentController = PaymentController.instance;
  final _paymentOptionTicks = Stream<void>.periodic(const Duration(seconds: 1));

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final width = size.width;

    return Scaffold(
      appBar: const CustomAppBar(
        title: "Payment",
        isTransparent: false,
        showBackButton: true,
      ),
      backgroundColor: Colors.grey[100],
      body: ListView(
        children: [
          /// 🧾 ORDER SUMMARY (small preview)
          Container(
            margin: const EdgeInsets.all(18),
            padding: EdgeInsets.all(width * 0.04),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text("${widget.items.length} items"),
                Obx(() {
                  final amount =
                      (paymentController.hasCheckout
                          ? paymentController.payableAmount.value
                          : null) ??
                      widget.totalAmount;
                  return Text(
                    '₹${amount.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  );
                }),
              ],
            ),
          ),

          /// 💳 PAYMENT SECTION
          Container(
            margin: EdgeInsets.symmetric(horizontal: width * 0.04),
            padding: EdgeInsets.all(width * 0.04),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                ),
              ],
            ),
            child: Obx(() {
              final ready = paymentController.checkoutReady.value;
              final loading = paymentController.isLoading.value;
              final activeCheckout = paymentController.hasCheckout;
              final expiry = paymentController.paymentExpiresAt.value;

              return StreamBuilder<void>(
                stream: _paymentOptionTicks,
                builder: (context, _) {
                  final reservationActive =
                      activeCheckout &&
                      (expiry == null || expiry.isAfter(DateTime.now()));
                  final locked = !ready || loading || reservationActive;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Payment Options',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (reservationActive) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Cashfree is locked in while this checkout is active.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                      const SizedBox(height: 15),
                      _paymentCard(
                        'Pay online with Cashfree (UPI, cards, net banking)',
                        'Cashfree',
                        Icons.account_balance_wallet,
                        selected:
                            reservationActive || selectedPayment == 'Cashfree',
                        enabled: !locked,
                      ),
                      _paymentCard(
                        'Cash on Delivery',
                        'COD',
                        Icons.money,
                        selected:
                            !reservationActive && selectedPayment == 'COD',
                        enabled: !locked,
                      ),
                    ],
                  );
                },
              );
            }),
          ),

          const GroceryCheckoutStatus(recheckExpired: true),

          /// 🟢 PAY BUTTON
          Container(
            padding: const EdgeInsets.all(12),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: Obx(
                () => ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    disabledBackgroundColor: Colors.green.shade300,
                  ),
                  onPressed:
                      !paymentController.checkoutReady.value ||
                          paymentController.isLoading.value ||
                          paymentController.hasCheckout
                      ? null
                      : () => paymentController.processPayment(
                          items: widget.items,
                          address: widget.address,
                          totalAmount: widget.totalAmount,
                          paymentMethod: selectedPayment,
                          couponCode: widget.couponCode,
                          currentLat: widget.currentLat,
                          currentLng: widget.currentLng,
                          deliveryType: widget.deliveryType,
                          scheduledDate: widget.scheduledDate,
                          scheduledSlotStart: widget.scheduledSlotStart,
                          scheduledSlotEnd: widget.scheduledSlotEnd,
                        ),
                  child: paymentController.isLoading.value
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          "Proceed to Pay",
                          style: TextStyle(color: Colors.white),
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _paymentCard(
    String title,
    String value,
    IconData icon, {
    required bool selected,
    required bool enabled,
  }) {
    final foreground = enabled || selected
        ? Colors.green
        : Colors.grey.shade600;

    return Semantics(
      selected: selected,
      enabled: enabled,
      button: true,
      child: GestureDetector(
        onTap: enabled ? () => setState(() => selectedPayment = value) : null,
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: selected
                ? Colors.green.shade50
                : (enabled ? Colors.white : Colors.grey.shade100),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? Colors.green : Colors.grey.shade300,
            ),
          ),
          child: Row(
            children: [
              Icon(icon, color: foreground),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: enabled || selected
                      ? null
                      : TextStyle(color: foreground),
                ),
              ),
              if (selected)
                Icon(
                  enabled ? Icons.check_circle : Icons.lock_outline,
                  color: foreground,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

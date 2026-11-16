import 'package:instant_delivery/widgets/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:instant_delivery/widgets/navigation/bottom_navigation.dart';
import '../services/api_service.dart';
import '../services/cashfree_checkout.dart';

class PaymentController extends GetxController {
  var isLoading = false.obs;

  final ApiService _apiService = ApiService();

  // Store pending order details (used in _handleSuccess after payment)
  List? _pendingItems;
  dynamic _pendingAddress;
  double? _pendingAmount;
  String? _pendingMethod;
  String? _pendingCouponCode;
  String? _currentLat;
  String? _currentLng;
  String? _pendingDeliveryType;
  String? _pendingScheduledDate;
  String? _pendingScheduledSlotStart;
  String? _pendingScheduledSlotEnd;

  Future<void> processPayment({
    required List items,
    required dynamic address,
    required double totalAmount,
    required String paymentMethod,
    String? couponCode,
    String? currentLat,
    String? currentLng,
    String deliveryType = 'ASAP',
    String? scheduledDate,
    String? scheduledSlotStart,
    String? scheduledSlotEnd,
  }) async {
    try {
      isLoading.value = true;

      // Validate location, service area, and stock before charging.
      final validateRes = await _apiService.validateOrder(
        items: items,
        addressId: address.id,
        currentLat: currentLat,
        currentLng: currentLng,
      );

      final validateStatus = validateRes["statusCode"];
      final validateData = validateRes["data"];

      if (validateStatus == 400) {
        final data = validateData;
        String errorMsg = "Validation failed. Please try again.";

        if (data is List && data.isNotEmpty) {
          errorMsg = data.first.toString();
        } else if (data is Map) {
          final val = data.values.first;
          errorMsg = val is List ? val.first.toString() : val.toString();
        }

        _showErrorSheet(errorMsg);
        return;
      }
      if (validateStatus != 200) {
        _showErrorSheet("Something went wrong. Please try again.");
        return;
      }

      // Keep checkout details in memory; the server creates an app order only
      // after Cashfree payment verification succeeds.
      _pendingItems = items;
      _pendingAddress = address;
      _pendingAmount = totalAmount;
      _pendingMethod = paymentMethod;
      _pendingCouponCode = couponCode;
      _currentLat = currentLat;
      _currentLng = currentLng;
      _pendingDeliveryType = deliveryType;
      _pendingScheduledDate = scheduledDate;
      _pendingScheduledSlotStart = scheduledSlotStart;
      _pendingScheduledSlotEnd = scheduledSlotEnd;

      // COD stays outside the online payment gateway.
      if (paymentMethod == "COD") {
        await _createOrder(paymentStatus: "PENDING");
        return;
      }

      await _startCashfreePayment();
    } catch (e) {
      AppSnackbar.show("Error", e.toString());
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _startCashfreePayment() async {
    final created = await _apiService.createOrder(
      items: _pendingItems!,
      address_id: _pendingAddress!.id,
      totalAmount: _pendingAmount!,
      paymentMethod: 'cashfree',
      paymentStatus: 'PENDING',
      couponCode: _pendingCouponCode,
      currentLat: _currentLat,
      currentLng: _currentLng,
      deliveryType: _pendingDeliveryType ?? 'ASAP',
      scheduledDate: _pendingScheduledDate,
      scheduledSlotStart: _pendingScheduledSlotStart,
      scheduledSlotEnd: _pendingScheduledSlotEnd,
    );
    final data = created['data'];
    if (created['statusCode'] != 200 && created['statusCode'] != 201) {
      _showErrorSheet(_orderError(data));
      return;
    }

    final orderData = data is Map ? data : const <String, dynamic>{};
    final cashfree = orderData['cashfree'] is Map
        ? orderData['cashfree'] as Map
        : orderData;
    final cashfreeOrderId =
        cashfree['cashfree_order_id']?.toString() ??
        cashfree['order_id']?.toString() ??
        '';
    final paymentSessionId = cashfree['payment_session_id']?.toString() ?? '';
    if (cashfreeOrderId.isEmpty || paymentSessionId.isEmpty) {
      _showErrorSheet(
        'The server did not return Cashfree checkout details. Please try again.',
      );
      return;
    }

    final result = await CashfreeCheckout.pay(
      orderId: cashfreeOrderId,
      paymentSessionId: paymentSessionId,
    );

    // Checkout callbacks are not proof of payment. Ask our server to verify
    // the Cashfree payment before the backend creates the app order.
    try {
      final verification = await _apiService.verifyPayment({
        'cashfree_order_id': result.orderId.isEmpty
            ? cashfreeOrderId
            : result.orderId,
      });
      final verified = verification is Map ? verification : const {};
      if ((verified['payment_status'] ?? '').toString().toUpperCase() ==
          'PAID') {
        _clearPending();
        _showOrderPlaced();
      } else {
        _showErrorSheet(
          result.errorMessage ?? 'Payment was not completed. Please try again.',
        );
      }
    } catch (_) {
      AppSnackbar.show(
        'Payment status pending',
        'We could not confirm your payment yet. Please check your orders or contact support.',
        snackPosition: SnackPosition.TOP,
      );
    }
  }

  // COD orders are created immediately; online orders are created only after
  // the backend verifies the Cashfree payment.
  Future<void> _createOrder({required String paymentStatus}) async {
    try {
      isLoading.value = true;

      final res = await _apiService.createOrder(
        items: _pendingItems!,
        address_id: _pendingAddress!.id,
        totalAmount: _pendingAmount!,
        paymentMethod: _pendingMethod!,
        paymentStatus: paymentStatus,
        couponCode: _pendingCouponCode,
        currentLat: _currentLat,
        currentLng: _currentLng,
        deliveryType: _pendingDeliveryType ?? 'ASAP',
        scheduledDate: _pendingScheduledDate,
        scheduledSlotStart: _pendingScheduledSlotStart,
        scheduledSlotEnd: _pendingScheduledSlotEnd,
      );

      final statusCode = res["statusCode"];
      final resData = res["data"];

      if (statusCode != 200 && statusCode != 201) {
        _showErrorSheet(_orderError(resData));
        return;
      }

      _clearPending();
      _showOrderPlaced();
    } catch (e) {
      AppSnackbar.show(
        "Error",
        "Order creation failed — contact support",
        snackPosition: SnackPosition.TOP,
      );
    } finally {
      isLoading.value = false;
    }
  }

  String _orderError(dynamic data) {
    if (data is Map) {
      return (data['location'] ??
              data['pincode'] ??
              data['error'] ??
              data['message'] ??
              'Order creation failed')
          .toString();
    }
    return 'Order creation failed. Please try again.';
  }

  void _showOrderPlaced() {
    AppSnackbar.show(
      'Success',
      'Order Placed Successfully!',
      snackPosition: SnackPosition.TOP,
    );
    Get.offAll(() => const MainNavigation(initialIndex: 2));
  }

  void _clearPending() {
    _pendingItems = null;
    _pendingAddress = null;
    _pendingAmount = null;
    _pendingMethod = null;
    _pendingCouponCode = null;
    _currentLat = null;
    _currentLng = null;
    _pendingDeliveryType = null;
    _pendingScheduledDate = null;
    _pendingScheduledSlotStart = null;
    _pendingScheduledSlotEnd = null;
  }

  void _showErrorSheet(String message) {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.location_off_rounded,
                color: Colors.red.shade400,
                size: 36,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              "Order Failed",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () => Get.back(),
                child: const Text(
                  "Back",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      isScrollControlled: true,
    );
  }

  @override
  void onClose() {
    super.onClose();
  }
}

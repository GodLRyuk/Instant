import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:instant_delivery/config/app_config.dart';
import 'package:instant_delivery/services/checkout_error.dart';
import 'package:instant_delivery/pages/orders/order_detail_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:instant_delivery/widgets/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:instant_delivery/widgets/navigation/bottom_navigation.dart';
import '../services/api_service.dart';
import '../services/cashfree_checkout.dart';

class PaymentController extends GetxController {
  static PaymentController get instance => Get.isRegistered<PaymentController>()
      ? Get.find<PaymentController>()
      : Get.put(PaymentController(), permanent: true);

  final isLoading = false.obs;
  final checkoutReady = false.obs;
  final cashfreeReference = ''.obs;
  final checkoutStatus = ''.obs;
  final statusMessage = ''.obs;
  final checkoutLaunchError = ''.obs;
  final payableAmount = Rxn<double>();
  final paymentExpiresAt = Rxn<DateTime>();

  final ApiService _apiService = ApiService();
  String? _checkoutKey;
  String? _paymentSessionId;

  bool get canResumeCheckout =>
      checkoutStatus.value == 'PENDING' &&
      checkoutLaunchError.value.isNotEmpty &&
      _paymentSessionId != null;

  bool get hasCheckout =>
      cashfreeReference.value.isNotEmpty &&
      checkoutStatus.value != 'FAILED' &&
      checkoutStatus.value != 'EXPIRED' &&
      checkoutStatus.value != 'REFUNDED';

  Future<void> restoreCheckout({bool dismissClosedCheckout = false}) async {
    if (isLoading.value) return;
    isLoading.value = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getInt('user_id');
      final key = userId == null || userId <= 0
          ? null
          : 'grocery_checkout.${AppConfig.baseUrl}.$userId';
      if (_checkoutKey == key && checkoutReady.value) {
        if (dismissClosedCheckout) _dismissClosedCheckout();
        return;
      }
      _checkoutKey = key;
      _paymentSessionId = null;
      checkoutLaunchError.value = '';
      final saved = key == null ? null : prefs.getString(key);
      final checkout = saved == null ? const {} : jsonDecode(saved) as Map;
      cashfreeReference.value = checkout['reference'] as String? ?? '';
      paymentExpiresAt.value = DateTime.tryParse(
        checkout['expires_at'] as String? ?? '',
      );
      checkoutStatus.value = cashfreeReference.value.isEmpty ? '' : 'PENDING';
      payableAmount.value = double.tryParse(
        checkout['amount']?.toString() ?? '',
      );
      statusMessage.value = '';
      checkoutReady.value = true;
    } finally {
      isLoading.value = false;
    }
  }

  void _dismissClosedCheckout() {
    final status = checkoutStatus.value;
    if (status != 'FAILED' && status != 'EXPIRED') return;
    cashfreeReference.value = '';
    checkoutStatus.value = '';
    statusMessage.value = '';
    paymentExpiresAt.value = null;
    payableAmount.value = null;
  }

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
    if (isLoading.value || hasCheckout) return;
    payableAmount.value = null;
    isLoading.value = true;
    try {
      if (paymentMethod != 'COD' && _checkoutKey == null) {
        _showErrorSheet('Please sign in again before paying online.');
        return;
      }

      final validation = await _apiService.validateOrder(
        items: items,
        addressId: address.id,
        couponCode: couponCode,
        currentLat: currentLat,
        currentLng: currentLng,
      );
      if (validation['statusCode'] != 200) {
        await _showCheckoutError(validation['data']);
        return;
      }

      final created = await _apiService.createOrder(
        items: items,
        address_id: address.id,
        totalAmount: totalAmount,
        paymentMethod: paymentMethod == 'COD' ? 'COD' : 'cashfree',
        paymentStatus: 'PENDING',
        couponCode: couponCode,
        currentLat: currentLat,
        currentLng: currentLng,
        deliveryType: deliveryType,
        scheduledDate: scheduledDate,
        scheduledSlotStart: scheduledSlotStart,
        scheduledSlotEnd: scheduledSlotEnd,
      );
      if (created['statusCode'] != 200 && created['statusCode'] != 201) {
        await _showCheckoutError(created['data']);
        return;
      }

      final data = created['data'];
      final orderData = data is Map ? data : const {};
      payableAmount.value = double.tryParse(
        orderData['amount']?.toString() ?? '',
      );
      if (paymentMethod == 'COD') {
        _showOrderPlaced(
          int.tryParse('${orderData['order_id'] ?? orderData['id']}'),
        );
        return;
      }
      final cashfree = orderData['cashfree'] is Map
          ? orderData['cashfree'] as Map
          : orderData;
      final reference =
          (cashfree['cashfree_order_id'] ??
                  cashfree['order_id'] ??
                  orderData['payment_intent_id'])
              ?.toString()
              .trim();
      final session = cashfree['payment_session_id']?.toString().trim();
      if (reference == null || reference.isEmpty) {
        _showErrorSheet(
          'We couldn’t open Cashfree checkout. Please try again.',
        );
        return;
      }

      cashfreeReference.value = reference;
      checkoutStatus.value = '';
      statusMessage.value = '';
      checkoutLaunchError.value = '';
      _paymentSessionId = session == null || session.isEmpty ? null : session;
      final expiry =
          orderData['payment_expires_at'] ?? cashfree['payment_expires_at'];
      paymentExpiresAt.value = DateTime.tryParse(expiry?.toString() ?? '');
      final prefs = await SharedPreferences.getInstance();
      final key = _checkoutKey!;
      if (!await prefs.setString(
        key,
        jsonEncode({
          'reference': reference,
          'expires_at': expiry?.toString(),
          'amount': payableAmount.value,
        }),
      )) {
        throw StateError('Could not save checkout reference');
      }
      if (_paymentSessionId == null) {
        checkoutStatus.value = 'PENDING';
        checkoutLaunchError.value =
            'The server didn’t return a Cashfree payment session.';
        return;
      }

      await _openCheckout(_paymentSessionId!);
    } on DioException catch (error) {
      await _showCheckoutError(checkoutClientErrorData(error));
    } catch (_) {
      _showErrorSheet(
        'We couldn’t continue checkout. Please check your payment status if you already started paying.',
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> resumeCheckout() async {
    final session = _paymentSessionId;
    if (isLoading.value || !canResumeCheckout || session == null) return;
    isLoading.value = true;
    try {
      await _verifyCheckout();
      if (!canResumeCheckout || statusMessage.value.isNotEmpty) return;
      final expiry = paymentExpiresAt.value;
      if (expiry != null && !expiry.isAfter(DateTime.now())) {
        statusMessage.value =
            'The checkout window ended. Check your payment status for updates.';
        return;
      }
      await _openCheckout(session);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _openCheckout(String session) async {
    checkoutStatus.value = '';
    checkoutLaunchError.value = '';
    final checkout = await CashfreeCheckout.pay(
      orderId: cashfreeReference.value,
      paymentSessionId: session,
    );
    await _verifyCheckout();
    if (cashfreeReference.value.isNotEmpty && checkoutStatus.value.isEmpty) {
      checkoutStatus.value = 'PENDING';
    }
    if (checkoutStatus.value == 'PENDING' && checkout.errorMessage != null) {
      final message = checkout.errorMessage!.trim();
      checkoutLaunchError.value =
          message.isEmpty ? 'Cashfree checkout ended with an error.' : message;
    }
  }

  Future<void> recheckCheckout({bool dismissClosedCheckout = false}) async {
    if (isLoading.value || !hasCheckout) return;
    isLoading.value = true;
    try {
      await _verifyCheckout();
      if (dismissClosedCheckout) _dismissClosedCheckout();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _verifyCheckout() async {
    statusMessage.value = '';
    try {
      final verification = await _apiService.verifyPayment({
        'cashfree_order_id': cashfreeReference.value,
      });
      await _applyVerification(verification);
    } on DioException catch (error) {
      await _applyVerification(checkoutClientErrorData(error));
    } catch (_) {
      statusMessage.value =
          'We couldn’t check your payment. Check again in a moment.';
    }
  }

  Future<void> _applyVerification(dynamic data) async {
    final response = data is Map ? data : const {};
    const statuses = {
      'PAID',
      'PENDING',
      'FAILED',
      'EXPIRED',
      'REFUND_PENDING',
      'REFUNDED',
      'REFUND_FAILED',
    };
    final status = [response['status'], response['payment_status']]
        .map((value) => value?.toString().trim().toUpperCase())
        .firstWhere(statuses.contains, orElse: () => null);

    switch (status) {
      case 'PAID':
        final orderId = int.tryParse('${response['order_id']}');
        if (orderId != null && orderId > 0) {
          await _clearCheckout();
          _showOrderPlaced(orderId);
          return;
        }
        statusMessage.value =
            'Your payment was received. Check again for your order.';
        return;
      case 'FAILED':
      case 'EXPIRED':
      case 'REFUNDED':
        checkoutStatus.value = status!;
        _paymentSessionId = null;
        checkoutLaunchError.value = '';
        await _forgetSavedCheckout();
        return;
      case 'REFUND_PENDING':
      case 'REFUND_FAILED':
      case 'PENDING':
        checkoutStatus.value = status!;
        return;
      default:
        statusMessage.value =
            checkoutApiMessage(data) ??
            'We couldn’t confirm your payment status. Check again in a moment.';
    }
  }

  Future<void> _forgetSavedCheckout() async {
    final key = _checkoutKey;
    if (key == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
  }

  Future<void> _clearCheckout() async {
    await _forgetSavedCheckout();
    cashfreeReference.value = '';
    checkoutStatus.value = '';
    _paymentSessionId = null;
    checkoutLaunchError.value = '';
    statusMessage.value = '';
    paymentExpiresAt.value = null;
  }

  Future<void> _showCheckoutError(dynamic data) async {
    final message = checkoutApiMessage(data);
    final stockUnavailable = await refreshCartAfterStockError(data);
    _showErrorSheet(
      message ??
          (stockUnavailable
              ? 'An item is no longer available in the requested quantity. Review your cart.'
              : 'We couldn’t place your order. Please try again.'),
    );
  }

  void _showOrderPlaced(int? orderId) {
    AppSnackbar.show(
      'Order placed',
      payableAmount.value == null
          ? 'Your order was placed successfully.'
          : 'Order total ₹${payableAmount.value!.toStringAsFixed(2)}',
      snackPosition: SnackPosition.TOP,
    );
    Get.offAll(() => const MainNavigation(initialIndex: 1));
    if (orderId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Get.to(() => OrderDetailPage(orderId: orderId));
      });
    }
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
                Icons.error_outline_rounded,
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
}

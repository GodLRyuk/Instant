import 'dart:async';

import 'package:flutter_cashfree_pg_sdk/api/cfpayment/cfwebcheckoutpayment.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpaymentgateway/cfpaymentgatewayservice.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfsession/cfsession.dart';
import 'package:flutter_cashfree_pg_sdk/utils/cfenums.dart';
import 'package:instant_delivery/config/app_config.dart';
import 'package:instant_delivery/services/log_service.dart';

/// Opens Cashfree checkout using a payment session created by our backend.
/// A callback only means checkout returned; the backend must verify payment.
class CashfreeCheckout {
  static Future<CashfreeCheckoutResult> pay({
    required String orderId,
    required String paymentSessionId,
  }) async {
    final completer = Completer<CashfreeCheckoutResult>();
    final gateway = CFPaymentGatewayService();

    gateway.setCallback(
      (returnedOrderId) {
        if (!completer.isCompleted) {
          completer.complete(
            CashfreeCheckoutResult(
              orderId: returnedOrderId,
              errorMessage: null,
            ),
          );
        }
      },
      (error, returnedOrderId) {
        if (!completer.isCompleted) {
          completer.complete(
            CashfreeCheckoutResult(
              orderId: returnedOrderId,
              errorMessage: error.getMessage(),
            ),
          );
        }
      },
    );

    try {
      final useProduction = AppConfig.isCashfreeProduction;
      LogService.d(
        'Starting Cashfree checkout in '
        '${useProduction ? 'production' : 'sandbox'} environment.',
      );
      final session = CFSessionBuilder()
          .setEnvironment(
            useProduction ? CFEnvironment.PRODUCTION : CFEnvironment.SANDBOX,
          )
          .setOrderId(orderId)
          .setPaymentSessionId(paymentSessionId)
          .build();
      final payment = CFWebCheckoutPaymentBuilder().setSession(session).build();
      await gateway.doPayment(payment);
      return await completer.future;
    } catch (error) {
      return CashfreeCheckoutResult(
        orderId: orderId,
        errorMessage: error.toString(),
      );
    }
  }
}

class CashfreeCheckoutResult {
  const CashfreeCheckoutResult({
    required this.orderId,
    required this.errorMessage,
  });

  final String orderId;
  final String? errorMessage;
}

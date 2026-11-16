import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

enum AppEnvironment {
  dev,
  uat,
  prod;

  static AppEnvironment fromString(String value) {
    switch (value.toLowerCase()) {
      case 'prod':
      case 'production':
        return AppEnvironment.prod;
      case 'uat':
      case 'staging':
        return AppEnvironment.uat;
      case 'dev':
      case 'development':
      default:
        return AppEnvironment.dev;
    }
  }

  String get value => switch (this) {
    AppEnvironment.dev => 'dev',
    AppEnvironment.uat => 'uat',
    AppEnvironment.prod => 'prod',
  };
}

class AppConfig {
  static AppEnvironment get environment {
    const buildEnv = String.fromEnvironment('APP_ENV', defaultValue: '');
    if (buildEnv.isNotEmpty) {
      return AppEnvironment.fromString(buildEnv);
    }

    final dotenvEnv = dotenv.env['APP_ENV']?.trim();
    if (dotenvEnv != null && dotenvEnv.isNotEmpty) {
      return AppEnvironment.fromString(dotenvEnv);
    }

    return kReleaseMode ? AppEnvironment.prod : AppEnvironment.dev;
  }

  static bool get isProduction => environment == AppEnvironment.prod;
  static bool get isUat => environment == AppEnvironment.uat;

  static bool get isCashfreeProduction {
    const buildEnvironment = String.fromEnvironment(
      'CASHFREE_ENV',
      defaultValue: '',
    );
    final cashfreeEnvironment = buildEnvironment.isNotEmpty
        ? buildEnvironment.toLowerCase()
        : (dotenv.env['CASHFREE_ENV']?.trim().toLowerCase() ?? '');

    switch (cashfreeEnvironment) {
      case 'sandbox':
      case 'test':
        return false;
      case 'production':
      case 'prod':
      case 'live':
        return true;
      case '':
        return kReleaseMode && isProduction;
      default:
        throw StateError(
          'CASHFREE_ENV must be sandbox or production; received '
          '"$cashfreeEnvironment".',
        );
    }
  }

  static String get baseUrl {
    final prodUrl = dotenv.env['PROD_BASE_URL']?.trim() ?? '';
    final uatUrl = dotenv.env['UAT_BASE_URL']?.trim() ?? '';
    final devUrl = dotenv.env['DEV_BASE_URL']?.trim() ?? '';

    if (isProduction) {
      if (prodUrl.isNotEmpty) return prodUrl;
      throw StateError(
        'PROD_BASE_URL is missing from .env for production builds.',
      );
    }

    if (isUat) {
      if (uatUrl.isNotEmpty) return uatUrl;
      throw StateError('UAT_BASE_URL is missing from .env for UAT builds.');
    }

    if (devUrl.isNotEmpty) return devUrl;
    throw StateError(
      'DEV_BASE_URL is missing from .env for development builds.',
    );
  }

  static String get wsUrl {
    final prodWsUrl = dotenv.env['PROD_WS_URL']?.trim() ?? '';
    final uatWsUrl = dotenv.env['UAT_WS_URL']?.trim() ?? '';
    final devWsUrl = dotenv.env['DEV_WS_URL']?.trim() ?? '';

    if (isProduction) {
      if (prodWsUrl.isNotEmpty) return prodWsUrl;
      throw StateError(
        'PROD_WS_URL is missing from .env for production builds.',
      );
    }

    if (isUat) {
      if (uatWsUrl.isNotEmpty) return uatWsUrl;
      throw StateError('UAT_WS_URL is missing from .env for UAT builds.');
    }

    if (devWsUrl.isNotEmpty) return devWsUrl;
    throw StateError('DEV_WS_URL is missing from .env for development builds.');
  }

  static void validateRuntimeConfiguration() {
    final baseUri = Uri.parse(baseUrl);
    if (environment != AppEnvironment.dev && baseUri.scheme != 'https') {
      throw StateError('Base URL must use HTTPS in UAT and production builds.');
    }

    final wsUri = Uri.parse(wsUrl);
    if (environment != AppEnvironment.dev && wsUri.scheme != 'wss') {
      throw StateError(
        'WebSocket URL must use wss:// in UAT and production builds.',
      );
    }
  }

  // You can add other constants too
  static const int defaultConnectTimeout = 5; // seconds
  static const int defaultReceiveTimeout = 3; // seconds

  // Security Toggles
  static bool get allowRootedDevices => !isProduction;
  static bool get enforceScreenPrivacy => isProduction;
}

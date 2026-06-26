import 'package:flutter/foundation.dart';

class ApiConfig {
  static const String productionBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://your-api.onrender.com',
  );
  static const bool isProduction = bool.fromEnvironment(
    'IS_PRODUCTION',
    defaultValue: false,
  );

  static String get baseUrl {
    if (isProduction) {
      return productionBaseUrl;
    }
    if (kIsWeb) {
      return "http://127.0.0.1:8000";
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return "http://10.0.2.2:8000"; // emulator
    }
    // Default fallback for real device on same network
    return "http://10.214.228.120:8000"; 
  }
}

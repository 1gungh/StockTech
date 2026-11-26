import 'package:flutter/foundation.dart';

abstract final class ApiConfig {
  static const int port = 8000;
  static const String apiPrefix = '/api/v1';

  static String get baseUrl {
    if (kIsWeb) {
      return 'http://localhost:$port$apiPrefix';
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'http://10.0.2.2:$port$apiPrefix';

      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        return 'http://127.0.0.1:$port$apiPrefix';

      case TargetPlatform.fuchsia:
        return 'http://127.0.0.1:$port$apiPrefix';
    }
  }
}
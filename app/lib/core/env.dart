import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

/// 后端地址：
///   flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8014
/// 默认安卓模拟器用 10.0.2.2，桌面用 127.0.0.1。
class Env {
  static const String _override = String.fromEnvironment('API_BASE_URL');

  static String get apiBaseUrl {
    if (_override.isNotEmpty) return _override.replaceAll(RegExp(r'/$'), '');
    // 安卓默认连本机 8014（后端就跑在这台手机上）；连电脑时在「设置 → 服务器地址」改。
    if (!kIsWeb && Platform.isAndroid) return 'http://127.0.0.1:8014';
    return 'http://127.0.0.1:8014';
  }
}

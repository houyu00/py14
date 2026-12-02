import 'package:flutter/foundation.dart';

import '../data/models/models.dart';
import '../data/remote/api_client.dart';

class OfflineController extends ChangeNotifier {
  bool _offline = false;
  bool get offline => _offline;

  void markOffline() {
    if (_offline) return;
    _offline = true;
    notifyListeners();
  }

  void markOnline() {
    if (!_offline) return;
    _offline = false;
    notifyListeners();
  }
}

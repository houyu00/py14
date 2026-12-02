import 'package:flutter/foundation.dart';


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

import 'package:shared_preferences/shared_preferences.dart';

/// 轻量持久化：token、主题、提醒设置、上次用的邮箱。
class SessionStore {
  SessionStore._(this._prefs);
  final SharedPreferences _prefs;

  static const _kToken = 'auth.token';
  static const _kSavedAt = 'auth.saved_at';
  static const _kEmail = 'auth.last_email';
  static const _kTheme = 'ui.theme'; // light | dark | system
  static const _kReminderOn = 'reminder.on';
  static const _kReminderHour = 'reminder.hour';
  static const _kReminderMinute = 'reminder.minute';
  static const _kApiBase = 'net.api_base';

  static Future<SessionStore> load() async => SessionStore._(await SharedPreferences.getInstance());

  String? get token => _prefs.getString(_kToken);
  DateTime? get tokenSavedAt {
    final ms = _prefs.getInt(_kSavedAt);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  String? get lastEmail => _prefs.getString(_kEmail);

  Future<void> saveToken(String token, {String? email}) async {
    await _prefs.setString(_kToken, token);
    await _prefs.setInt(_kSavedAt, DateTime.now().millisecondsSinceEpoch);
    if (email != null) await _prefs.setString(_kEmail, email);
  }

  Future<void> clearToken() => _prefs.remove(_kToken);

  String get themeMode => _prefs.getString(_kTheme) ?? 'system';
  Future<void> setThemeMode(String mode) => _prefs.setString(_kTheme, mode);

  String? get apiBase => _prefs.getString(_kApiBase);
  Future<void> setApiBase(String url) => _prefs.setString(_kApiBase, url);
  Future<void> clearApiBase() => _prefs.remove(_kApiBase);

  bool get reminderEnabled => _prefs.getBool(_kReminderOn) ?? true;
  int get reminderHour => _prefs.getInt(_kReminderHour) ?? 20;
  int get reminderMinute => _prefs.getInt(_kReminderMinute) ?? 0;

  Future<void> setReminder({bool? enabled, int? hour, int? minute}) async {
    if (enabled != null) await _prefs.setBool(_kReminderOn, enabled);
    if (hour != null) await _prefs.setInt(_kReminderHour, hour);
    if (minute != null) await _prefs.setInt(_kReminderMinute, minute);
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/env.dart';
import 'core/offline.dart';
import 'core/session_store.dart';
import 'data/local/local_db.dart';
import 'data/models/models.dart';
import 'data/remote/api_client.dart';
import 'data/repos/app_repository.dart';

/// main() 里用真实实例覆盖这两个
final localDbProvider = Provider<LocalDb>((ref) => throw UnimplementedError('LocalDb 未初始化'));
final sessionStoreProvider = Provider<SessionStore>((ref) => throw UnimplementedError('SessionStore 未初始化'));

class SessionState {
  const SessionState({this.token, this.user, this.lastEmail = ''});
  final String? token;
  final User? user;
  final String lastEmail;

  bool get signedIn => token != null && token!.isNotEmpty;

  SessionState copyWith({String? token, User? user, String? lastEmail, bool clear = false}) => SessionState(
        token: clear ? null : (token ?? this.token),
        user: clear ? null : (user ?? this.user),
        lastEmail: lastEmail ?? this.lastEmail,
      );
}

/// 只负责登录态本身；它不依赖 repository，避免 provider 循环。
class SessionController extends StateNotifier<SessionState> {
  SessionController(this._store, this._db, this._offline)
      : super(SessionState(token: _store.token, lastEmail: _store.lastEmail ?? ''));

  final SessionStore _store;
  final LocalDb _db;
  final OfflineController _offline;

  ApiClient _client([String? token]) => ApiClient(baseUrl: Env.apiBaseUrl)..token = token;

  Future<void> login(String email, String password) async {
    final api = _client();
    final data = await api.login(email.trim(), password);
    final token = data['token'] as String;
    await _store.saveToken(token, email: email.trim());
    state = SessionState(
      token: token,
      user: User.fromJson((data['user'] as Map).cast<String, dynamic>()),
      lastEmail: email.trim(),
    );
    _offline.markOnline();
  }

  Future<void> register(String email, String password, String nickname) async {
    final api = _client();
    final data = await api.register(email.trim(), password, nickname.trim()) ?? {};
    final token = data['token'] as String?;
    if (token == null) throw ApiException('注册没有返回登录凭证');
    await _store.saveToken(token, email: email.trim());
    state = SessionState(
      token: token,
      user: User.fromJson((data['user'] as Map).cast<String, dynamic>()),
      lastEmail: email.trim(),
    );
    _offline.markOnline();
  }

  void updateUser(User user) => state = state.copyWith(user: user);

  Future<void> logout() async {
    try {
      await _client(state.token).logout();
    } on ApiException {
      // 离线也允许本地退出
    }
    await _store.clearToken();
    await _db.clearCache();
    state = SessionState(lastEmail: state.lastEmail);
  }
}

final sessionProvider = StateNotifierProvider<SessionController, SessionState>((ref) {
  return SessionController(
    ref.watch(sessionStoreProvider),
    ref.watch(localDbProvider),
    ref.watch(offlineControllerProvider),
  );
});

final offlineControllerProvider = Provider<OfflineController>((ref) {
  final c = OfflineController();
  ref.onDispose(c.dispose);
  return c;
});

/// 服务器地址：优先用「设置」里保存的，否则用编译期/平台默认值。
final apiBaseProvider = StateProvider<String>((ref) {
  final store = ref.watch(sessionStoreProvider);
  final saved = store.apiBase;
  return (saved == null || saved.isEmpty) ? Env.apiBaseUrl : saved;
});

final apiClientProvider = Provider<ApiClient>((ref) {
  final session = ref.watch(sessionProvider);
  final base = ref.watch(apiBaseProvider);
  return ApiClient(baseUrl: base)..token = session.token;
});

final repositoryProvider = Provider<AppRepository>((ref) {
  return AppRepository(
    api: ref.watch(apiClientProvider),
    db: ref.watch(localDbProvider),
    session: ref.watch(sessionStoreProvider),
    offline: ref.watch(offlineControllerProvider),
  );
});

// ---------------- 今日 ----------------

class TodayState {
  const TodayState({required this.data, required this.offline, this.busy = false});
  final Today data;
  final bool offline;
  final bool busy;

  TodayState copyWith({Today? data, bool? offline, bool? busy}) =>
      TodayState(data: data ?? this.data, offline: offline ?? this.offline, busy: busy ?? this.busy);
}

class TodayController extends AsyncNotifier<TodayState> {
  @override
  Future<TodayState> build() async {
    final repo = ref.watch(repositoryProvider);
    final r = await repo.today();
    return TodayState(data: r.today, offline: r.offline);
  }

  Future<void> refresh() async {
    final repo = ref.read(repositoryProvider);
    state = await AsyncValue.guard(() async {
      final r = await repo.today(force: true);
      return TodayState(data: r.today, offline: r.offline);
    });
  }

  Future<void> checkin(int minutes) async {
    final current = state.valueOrNull;
    if (current == null || current.busy) return;
    state = AsyncData(current.copyWith(busy: true));
    try {
      final repo = ref.read(repositoryProvider);
      final c = await repo.checkin(current.data.task.id, minutes);
      state = AsyncData(current.copyWith(
        data: current.data.copyWith(checked: true, checkin: c),
        busy: false,
      ));
      ref.invalidate(overviewProvider);
      ref.invalidate(statsProvider);
    } catch (e) {
      state = AsyncData(current.copyWith(busy: false));
      rethrow;
    }
  }

  Future<void> undo() async {
    final current = state.valueOrNull;
    if (current == null) return;
    final repo = ref.read(repositoryProvider);
    await repo.undoCheckin(current.data.task.id);
    state = AsyncData(current.copyWith(
      data: current.data.copyWith(checked: false, clearCheckin: true),
    ));
    ref.invalidate(overviewProvider);
    ref.invalidate(statsProvider);
  }
}

final todayControllerProvider = AsyncNotifierProvider<TodayController, TodayState>(TodayController.new);

// ---------------- 总览 / 统计 ----------------

final overviewProvider = FutureProvider.autoDispose<OverviewResult>((ref) {
  return ref.watch(repositoryProvider).overview();
});

final statsProvider = FutureProvider.autoDispose<StatsResult>((ref) {
  return ref.watch(repositoryProvider).stats();
});

// ---------------- 笔记 ----------------

final noteSearchProvider = StateProvider.autoDispose<String>((ref) => '');

final notesProvider = FutureProvider.autoDispose<List<Note>>((ref) {
  final keyword = ref.watch(noteSearchProvider);
  return ref.watch(repositoryProvider).notes(keyword: keyword);
});

// ---------------- 错题本 ----------------

final mistakeSearchProvider = StateProvider.autoDispose<String>((ref) => '');
final mistakesUnmasteredOnlyProvider = StateProvider.autoDispose<bool>((ref) => false);

final mistakesProvider = FutureProvider.autoDispose<List<Mistake>>((ref) {
  final keyword = ref.watch(mistakeSearchProvider);
  final onlyOpen = ref.watch(mistakesUnmasteredOnlyProvider);
  return ref.watch(repositoryProvider).mistakes(keyword: keyword, unmasteredOnly: onlyOpen);
});

// ---------------- 设置 ----------------

class ThemeModeController extends StateNotifier<ThemeMode> {
  ThemeModeController(this._store) : super(_decode(_store.themeMode));
  final SessionStore _store;

  static ThemeMode _decode(String v) => switch (v) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };

  static String _encode(ThemeMode m) => switch (m) {
        ThemeMode.light => 'light',
        ThemeMode.dark => 'dark',
        _ => 'system',
      };

  Future<void> setMode(ThemeMode mode) async {
    state = mode;
    await _store.setThemeMode(_encode(mode));
  }
}

final themeModeProvider = StateNotifierProvider<ThemeModeController, ThemeMode>((ref) {
  return ThemeModeController(ref.watch(sessionStoreProvider));
});

class ReminderSettings {
  const ReminderSettings({required this.enabled, required this.hour, required this.minute});
  final bool enabled;
  final int hour;
  final int minute;

  String get label => '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}

class ReminderController extends StateNotifier<ReminderSettings> {
  ReminderController(this._store)
      : super(ReminderSettings(
          enabled: _store.reminderEnabled,
          hour: _store.reminderHour,
          minute: _store.reminderMinute,
        ));

  final SessionStore _store;

  Future<void> update({bool? enabled, int? hour, int? minute}) async {
    state = ReminderSettings(
      enabled: enabled ?? state.enabled,
      hour: hour ?? state.hour,
      minute: minute ?? state.minute,
    );
    await _store.setReminder(enabled: enabled, hour: hour, minute: minute);
  }
}

final reminderProvider = StateNotifierProvider<ReminderController, ReminderSettings>((ref) {
  return ReminderController(ref.watch(sessionStoreProvider));
});

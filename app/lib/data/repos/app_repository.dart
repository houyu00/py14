import '../../core/offline.dart';
import '../../core/session_store.dart';
import '../local/local_db.dart';
import '../models/models.dart';
import '../remote/api_client.dart';

class AppRepository {
  AppRepository({
    required this.api,
    required this.db,
    required this.session,
    required this.offline,
  });

  final ApiClient api;
  final LocalDb db;
  final SessionStore session;
  final OfflineController offline;

  static const _kToday = 'today';
  static const _kOverview = 'overview';
  static const _kStats = 'stats';
  static const _kNotes = 'notes';

  // ---------- 账号 ----------

  Future<User> login(String email, String password) async {
    final data = await api.login(email, password);
    api.token = data['token'] as String;
    await session.saveToken(api.token!, email: email);
    offline.markOnline();
    return User.fromJson((data['user'] as Map).cast<String, dynamic>());
  }

  Future<User> register(String email, String password, String nickname) async {
    final data = await api.register(email, password, nickname) ?? {};
    api.token = data['token'] as String?;
    if (api.token != null) await session.saveToken(api.token!, email: email);
    offline.markOnline();
    return User.fromJson((data['user'] as Map).cast<String, dynamic>());
  }

  Future<User> me() async {
    final data = await api.me();
    return User.fromJson(data);
  }

  Future<void> logout() async {
    try {
      await api.logout();
    } on ApiException {
      // 离线也允许本地退出
    }
    await session.clearToken();
    await db.clearCache();
  }

  /// 剩余不足 2 天时自动续期；失败不打断使用。
  Future<void> refreshTokenIfNeeded() async {
    final savedAt = session.tokenSavedAt;
    if (savedAt == null) return;
    if (DateTime.now().difference(savedAt).inHours < 24 * 5) return;
    try {
      final data = await api.refresh();
      api.token = data['token'] as String;
      await session.saveToken(api.token!);
    } on ApiException {
      // 过期就由 401 处理，网络问题下次再试
    }
  }

  // ---------- 今日 ----------

  Future<TodayResult> today({bool force = false}) async {
    if (!force) {
      final cached = await db.get(_kToday);
      if (cached is Map && await _cacheIsFresh(_kToday)) {
        // 命中缓存也静默拉一次，失败就用缓存
        try {
          final fresh = await api.today();
          await db.put(_kToday, fresh);
          offline.markOnline();
          return TodayResult(Today.fromJson(await _withPending(fresh)), offline: false);
        } on ApiException catch (e) {
          if (e.isUnauthorized) rethrow;
          offline.markOffline();
          return TodayResult(Today.fromJson(cached.cast<String, dynamic>()), offline: true);
        }
      }
    }
    try {
      final fresh = await api.today();
      await db.put(_kToday, fresh);
      offline.markOnline();
      return TodayResult(Today.fromJson(await _withPending(fresh)), offline: false);
    } on ApiException catch (e) {
      if (e.isUnauthorized) rethrow;
      offline.markOffline();
      final cached = await db.get(_kToday);
      if (cached is Map) return TodayResult(Today.fromJson(cached.cast<String, dynamic>()), offline: true);
      rethrow;
    }
  }

  Future<Checkin> checkin(int taskId, int minutes) async {
    try {
      final data = await api.checkin(taskId, minutes);
      offline.markOnline();
      await _patchCachedChecked(taskId, true, minutes: minutes);
      return Checkin.fromJson(data);
    } on ApiException catch (e) {
      if (e.isUnauthorized) rethrow;
      if (e is NetworkException) {
        offline.markOffline();
        await db.addPending('checkin', {'task_id': taskId, 'minutes_spent': minutes});
        await _patchCachedChecked(taskId, true, minutes: minutes);
        return Checkin(taskId: taskId, minutesSpent: minutes, doneAt: DateTime.now());
      }
      rethrow;
    }
  }

  Future<void> undoCheckin(int taskId) async {
    try {
      await api.undoCheckin(taskId);
      offline.markOnline();
      await _patchCachedChecked(taskId, false);
    } on ApiException catch (e) {
      if (e is NetworkException) {
        // 离线撤销：清掉还没发出去的打卡，标记本地未完成
        for (final p in await db.pending()) {
          if (p['kind'] == 'checkin' && (p['payload'] as Map)['task_id'] == taskId) {
            await db.removePending(p['id'] as int);
          }
        }
        offline.markOffline();
        await _patchCachedChecked(taskId, false);
        return;
      }
      rethrow;
    }
  }

  /// 把离线期间的打卡补发出去。
  Future<int> syncPending() async {
    final items = await db.pending();
    var sent = 0;
    for (final p in items) {
      if (p['kind'] != 'checkin') continue;
      final payload = p['payload'] as Map<String, dynamic>;
      try {
        await api.checkin(payload['task_id'] as int, (payload['minutes_spent'] as int?) ?? 0);
        await db.removePending(p['id'] as int);
        sent++;
        offline.markOnline();
      } on ApiException catch (e) {
        if (e.isUnauthorized) rethrow;
        break;
      }
    }
    return sent;
  }

  // ---------- 总览 / 统计 ----------

  Future<OverviewResult> overview({bool force = false}) async {
    final r = await _cachedCall<Overview>(
      key: _kOverview,
      path: () => api.overview(),
      parse: Overview.fromJson,
      force: force,
    );
    return OverviewResult(r.data, offline: r.offline, cachedAt: r.cachedAt);
  }

  Future<StatsResult> stats({bool force = false}) async {
    final r = await _cachedCall<Stats>(
      key: _kStats,
      path: () => api.stats(),
      parse: Stats.fromJson,
      force: force,
    );
    return StatsResult(r.data, offline: r.offline);
  }

  Future<void> setStartDate(DateTime date) async {
    final iso = date.toIso8601String().substring(0, 10);
    await api.setStartDate(iso);
    offline.markOnline();
    await db.remove(_kToday);
    await db.remove(_kOverview);
    await db.remove(_kStats);
  }

  // ---------- 笔记 ----------

  Future<List<Note>> notes({int? dayIndex, String keyword = ''}) async {
    try {
      final raw = await api.notes(dayIndex: dayIndex, keyword: keyword);
      final list = raw.map((e) => Note.fromJson((e as Map).cast<String, dynamic>())).toList();
      if (dayIndex == null && keyword.trim().isEmpty) {
        await db.put(_kNotes, list.map((n) => n.toJson()).toList());
      }
      offline.markOnline();
      return list;
    } on ApiException catch (e) {
      if (e.isUnauthorized) rethrow;
      offline.markOffline();
      final cached = await db.get(_kNotes);
      if (cached is List) {
        var list = cached.map((e) => Note.fromJson((e as Map).cast<String, dynamic>())).toList();
        if (dayIndex != null) list = list.where((n) => n.dayIndex == dayIndex).toList();
        final k = keyword.trim();
        if (k.isNotEmpty) list = list.where((n) => n.content.contains(k)).toList();
        return list;
      }
      rethrow;
    }
  }

  Future<Note> createNote(int dayIndex, String content) async {
    final data = await api.createNote(dayIndex, content);
    offline.markOnline();
    await db.remove(_kNotes);
    return Note.fromJson(data);
  }

  Future<Note> updateNote(int id, String content, {int? dayIndex}) async {
    final data = await api.updateNote(id, content, dayIndex: dayIndex);
    offline.markOnline();
    await db.remove(_kNotes);
    return Note.fromJson(data);
  }

  Future<List<Mistake>> mistakes({String keyword = '', bool unmasteredOnly = false}) async {
    final data = await api.mistakes(keyword: keyword, unmasteredOnly: unmasteredOnly);
    return data.map((e) => Mistake.fromJson((e as Map).cast<String, dynamic>())).toList();
  }

  Future<Mistake> createMistake(int dayIndex, String question, String reason) async {
    final j = await api.createMistake(dayIndex, question, reason);
    return Mistake.fromJson(j);
  }

  Future<Mistake> updateMistake(
    int id, {
    String? question,
    String? reason,
    bool? mastered,
    int? dayIndex,
  }) async {
    final j = await api.updateMistake(id, question: question, reason: reason, mastered: mastered, dayIndex: dayIndex);
    return Mistake.fromJson(j);
  }

  Future<void> deleteMistake(int id) => api.deleteMistake(id);

  Future<void> deleteNote(int id) async {
    await api.deleteNote(id);
    offline.markOnline();
    await db.remove(_kNotes);
  }

  Future<void> clearAllData() async {
    await db.clearCache();
    await session.clearToken();
  }

  // ---------- 内部 ----------

  Future<bool> _cacheIsFresh(String key) async {
    final at = await db.updatedAt(key);
    return at != null && DateTime.now().difference(at).inMinutes < 5;
  }

  Future<_Cached<T>> _cachedCall<T>({
    required String key,
    required Future<Map<String, dynamic>> Function() path,
    required T Function(Map<String, dynamic>) parse,
    required bool force,
  }) async {
    try {
      final data = await path();
      await db.put(key, data);
      offline.markOnline();
      return _Cached(parse(data), offline: false);
    } on ApiException catch (e) {
      if (e.isUnauthorized) rethrow;
      offline.markOffline();
      final cached = await db.get(key);
      if (cached is Map) {
        return _Cached(parse(cached.cast<String, dynamic>()), offline: true, cachedAt: await db.updatedAt(key));
      }
      rethrow;
    }
  }

  /// 把缓存里的 today 标记与离线打卡叠加
  Future<Map<String, dynamic>> _withPending(Map<String, dynamic> today) async {
    final pending = <int, int>{};
    for (final p in await db.pending()) {
      if (p['kind'] != 'checkin') continue;
      final payload = p['payload'] as Map<String, dynamic>;
      pending[payload['task_id'] as int] = (payload['minutes_spent'] as int?) ?? 0;
    }
    if (pending.isEmpty) return today;
    final task = (today['task'] as Map).cast<String, dynamic>();
    final id = task['id'] as int;
    if (!pending.containsKey(id)) return today;
    return {
      ...today,
      'checked': true,
      'checkin': {
        'task_id': id,
        'minutes_spent': pending[id] ?? 0,
        'done_at': DateTime.now().toUtc().toIso8601String(),
      },
    };
  }

  Future<void> _patchCachedChecked(int taskId, bool checked, {int? minutes}) async {
    final todayCache = await db.get(_kToday);
    if (todayCache is Map) {
      final map = todayCache.cast<String, dynamic>();
      final task = (map['task'] as Map).cast<String, dynamic>();
      if (task['id'] == taskId) {
        map['checked'] = checked;
        map['checkin'] = checked
            ? {
                'task_id': taskId,
                'minutes_spent': minutes ?? 0,
                'done_at': DateTime.now().toUtc().toIso8601String(),
              }
            : null;
        await db.put(_kToday, map);
      }
    }
    final overviewCache = await db.get(_kOverview);
    if (overviewCache is Map) {
      final map = overviewCache.cast<String, dynamic>();
      final items = (map['items'] as List).cast<Map<String, dynamic>>();
      var changed = false;
      for (final item in items) {
        final task = (item['task'] as Map).cast<String, dynamic>();
        if (task['id'] == taskId) {
          item['checked'] = checked;
          changed = true;
        }
      }
      if (changed) {
        map['completed'] = items.where((i) => i['checked'] == true).length;
        await db.put(_kOverview, map);
      }
    }
    // 打卡后统计缓存必然过期
    await db.remove(_kStats);
  }
}

class _Cached<T> {
  _Cached(this.data, {required this.offline, this.cachedAt});
  final T data;
  final bool offline;
  final DateTime? cachedAt;
}

class TodayResult {
  TodayResult(this.today, {required this.offline});
  final Today today;
  final bool offline;
}

class OverviewResult {
  OverviewResult(this.data, {required this.offline, this.cachedAt});
  final Overview data;
  final bool offline;
  final DateTime? cachedAt;
}

class StatsResult {
  StatsResult(this.data, {required this.offline});
  final Stats data;
  final bool offline;
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/notification_service.dart';
import 'core/session_store.dart';
import 'data/local/local_db.dart';
import 'providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final db = await LocalDb.open();
  final store = await SessionStore.load();
  await NotificationService.instance.init();

  final container = ProviderContainer(
    overrides: [
      localDbProvider.overrideWithValue(db),
      sessionStoreProvider.overrideWithValue(store),
    ],
  );
  // 让 container 跟随 App 生命周期，避免热重载时被回收
  container.read(localDbProvider);

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const Py14App(),
    ),
  );

  // 首屏之后再恢复会话：刷新 token、补拉用户信息、补同步离线打卡、重排通知
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    final repo = container.read(repositoryProvider);
    try {
      await repo.refreshTokenIfNeeded();
      await repo.syncPending();
      final user = await repo.me();
      container.read(sessionProvider.notifier).updateUser(user);
    } catch (_) {
      // 离线或 token 过期时静默失败，页面自己会提示
    }
    if (store.reminderEnabled) {
      await NotificationService.instance.scheduleDaily(store.reminderHour, store.reminderMinute);
    }
  });
}

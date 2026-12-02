import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/env.dart';
import '../../core/notification_service.dart';
import '../../providers.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final session = ref.watch(sessionProvider);
    final themeMode = ref.watch(themeModeProvider);
    final reminder = ref.watch(reminderProvider);
    final today = ref.watch(todayControllerProvider).valueOrNull?.data;
    final canNotify = NotificationService.instance.supported;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Text('设置', style: theme.textTheme.titleLarge),
        const SizedBox(height: 16),

        // 账号
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.wine.withValues(alpha: 0.1),
                  child: Text(
                    (session.user?.nickname.isNotEmpty ?? false) ? session.user!.nickname.substring(0, 1) : 'P',
                    style: const TextStyle(color: AppColors.wine, fontWeight: FontWeight.w700, fontSize: 18),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (session.user?.nickname.isNotEmpty ?? false) ? session.user!.nickname : '学习者',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(session.user?.email ?? session.lastEmail, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        const _SectionLabel('服务器'),
        Card(
          child: ListTile(
            title: const Text('后端地址'),
            subtitle: Text(
              ref.watch(apiBaseProvider),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: const Icon(Icons.edit_outlined, size: 20),
            onTap: () => _editBase(context, ref),
          ),
        ),
        const SizedBox(height: 20),

        const _SectionLabel('学习提醒'),
        Card(
          child: Column(
            children: [
              SwitchListTile.adaptive(
                value: reminder.enabled && canNotify,
                activeColor: AppColors.wine,
                title: const Text('每天提醒我打卡'),
                subtitle: Text(
                  canNotify ? (reminder.enabled ? '每天 ${reminder.label} 推送一次' : '已关闭') : '当前平台暂不支持本地提醒',
                ),
                onChanged: !canNotify
                    ? null
                    : (v) async {
                  await ref.read(reminderProvider.notifier).update(enabled: v);
                  if (v) {
                    await NotificationService.instance.requestPermission();
                    await NotificationService.instance.scheduleDaily(reminder.hour, reminder.minute);
                  } else {
                    await NotificationService.instance.cancel();
                  }
                  if (context.mounted) showToast(context, v ? '已开启提醒' : '已关闭提醒');
                },
              ),
              if (reminder.enabled) ...[
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  title: const Text('提醒时间'),
                  trailing: Text(reminder.label, style: theme.textTheme.titleSmall),
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay(hour: reminder.hour, minute: reminder.minute),
                    );
                    if (picked == null) return;
                    await ref
                        .read(reminderProvider.notifier)
                        .update(enabled: true, hour: picked.hour, minute: picked.minute);
                    await NotificationService.instance.scheduleDaily(picked.hour, picked.minute);
                    if (context.mounted) showToast(context, '提醒时间已改为 ${picked.format(context)}');
                  },
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),

        const _SectionLabel('外观'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                for (final mode in [ThemeMode.system, ThemeMode.light, ThemeMode.dark])
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: _ThemeChip(
                        label: switch (mode) {
                          ThemeMode.light => '浅色',
                          ThemeMode.dark => '深色',
                          _ => '跟随系统',
                        },
                        selected: themeMode == mode,
                        onTap: () => ref.read(themeModeProvider.notifier).setMode(mode),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        const _SectionLabel('学习计划'),
        Card(
          child: Column(
            children: [
              ListTile(
                title: const Text('计划开始日期'),
                subtitle: const Text('改日期后，天数、总览和统计都会跟着重算'),
                trailing: Text(
                  today == null ? '—' : '${today.startDate.month} 月 ${today.startDate.day} 日',
                  style: theme.textTheme.titleSmall,
                ),
                onTap: today == null ? null : () => _pickStartDate(context, ref, today.startDate),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                title: const Text('计划周期'),
                trailing: Text('${today?.totalDays ?? 14} 天', style: theme.textTheme.titleSmall),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        const _SectionLabel('数据'),
        Card(
          child: Column(
            children: [
              ListTile(
                title: const Text('清除本地缓存'),
                subtitle: const Text('只清这台手机上的缓存，不会删除打卡和笔记'),
                trailing: const Icon(Icons.cleaning_services_outlined, size: 20),
                onTap: () async {
                  await ref.read(localDbProvider).clearCache();
                  ref.invalidate(todayControllerProvider);
                  ref.invalidate(overviewProvider);
                  ref.invalidate(statsProvider);
                  ref.invalidate(notesProvider);
                  if (context.mounted) showToast(context, '缓存已清除');
                },
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                title: Text('退出登录', style: TextStyle(color: theme.colorScheme.error)),
                trailing: Icon(Icons.logout_rounded, size: 20, color: theme.colorScheme.error),
                onTap: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('退出登录？'),
                      content: const Text('本地缓存会被清空，打卡记录还在服务器上。'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
                        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('退出')),
                      ],
                    ),
                  );
                  if (ok == true) {
                    await ref.read(sessionProvider.notifier).logout();
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Center(
          child: Text('Python 两周学习打卡 · v1.0.0', style: theme.textTheme.bodySmall),
        ),
        const SizedBox(height: 4),
        Center(
          child: Text('14 天，每天 90 分钟，学完基础语法。', style: theme.textTheme.bodySmall),
        ),
      ],
    );
  }

  Future<void> _pickStartDate(BuildContext context, WidgetRef ref, DateTime current) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 2),
      helpText: '选择计划开始日期',
    );
    if (picked == null) return;
    try {
      await ref.read(repositoryProvider).setStartDate(DateTime(picked.year, picked.month, picked.day));
      ref.invalidate(todayControllerProvider);
      ref.invalidate(overviewProvider);
      ref.invalidate(statsProvider);
      if (context.mounted) showToast(context, '开始日期已更新');
    } catch (e) {
      if (context.mounted) showToast(context, e.toString().replaceFirst('ApiException: ', ''));
    }
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600, letterSpacing: 0.4),
      ),
    );
  }
}

class _ThemeChip extends StatelessWidget {
  const _ThemeChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.wine.withValues(alpha: 0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.wine : theme.colorScheme.onSurface.withValues(alpha: 0.12),
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: selected ? AppColors.wine : null,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _editBase(BuildContext context, WidgetRef ref) async {
  final store = ref.read(sessionStoreProvider);
  final ctrl = TextEditingController(text: ref.read(apiBaseProvider));
  final url = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('后端地址'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: ctrl,
            keyboardType: TextInputType.url,
            autocorrect: false,
            decoration: const InputDecoration(hintText: 'http://192.168.1.10:8014'),
          ),
          const SizedBox(height: 10),
          Text(
            '后端跑在这台手机上就填 http://127.0.0.1:8014；\n跑在电脑上就填电脑的局域网 IP，手机和电脑连同一个 WiFi。',
            style: Theme.of(ctx).textTheme.bodySmall,
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
        TextButton(
          onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
          child: const Text('保存'),
        ),
      ],
    ),
  );
  if (url == null) return;
  var clean = url.replaceAll(RegExp(r'/+$'), '');
  if (clean.isEmpty) {
    await store.clearApiBase();
    ref.read(apiBaseProvider.notifier).state = Env.apiBaseUrl;
  } else {
    if (!clean.startsWith('http://') && !clean.startsWith('https://')) clean = 'http://$clean';
    await store.setApiBase(clean);
    ref.read(apiBaseProvider.notifier).state = clean;
  }
  ref.invalidate(todayControllerProvider);
  ref.invalidate(overviewProvider);
  ref.invalidate(statsProvider);
  if (context.mounted) showToast(context, '地址已更新，重新拉取数据');
}

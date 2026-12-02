import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/models/models.dart';
import '../../data/repos/app_repository.dart';
import '../../providers.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/skeleton.dart';

class OverviewPage extends ConsumerWidget {
  const OverviewPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(overviewProvider);
    return RefreshIndicator(
      color: AppColors.pine,
      onRefresh: () async => ref.invalidate(overviewProvider),
      child: async.when(
        loading: () => ListView(
          padding: const EdgeInsets.all(20),
          children: const [
            SkeletonBox(height: 26, width: 120),
            SizedBox(height: 16),
            SkeletonBox(height: 60, radius: 14),
            SizedBox(height: 10),
            SkeletonBox(height: 60, radius: 14),
            SizedBox(height: 10),
            SkeletonBox(height: 60, radius: 14),
          ],
        ),
        error: (e, _) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const OfflineBanner(),
            const SizedBox(height: 80),
            EmptyState(
              icon: Icons.wifi_off_rounded,
              text: e.toString(),
              action: FilledButton(onPressed: () => ref.invalidate(overviewProvider), child: const Text('重试')),
            ),
          ],
        ),
        data: (result) => _OverviewBody(result: result),
      ),
    );
  }
}

class _OverviewBody extends StatelessWidget {
  const _OverviewBody({required this.result});
  final OverviewResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final sub = dark ? AppColors.darkSub : AppColors.lightSub;
    final o = result.data;

    final weeks = <int, List<OverviewItem>>{};
    for (final item in o.items) {
      weeks.putIfAbsent((item.dayIndex - 1) ~/ 7, () => []).add(item);
    }
    final weekKeys = weeks.keys.toList()..sort();

    final widgets = <Widget>[];
    widgets.add(Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '14 天线',
            style: theme.textTheme.headlineSmall?.copyWith(fontSize: 22, fontWeight: FontWeight.w600),
          ),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(bottom: 3),
            child: Text(
              '已完成 ${o.completed}/${o.totalDays} · 从 ${o.startDate.month}-${o.startDate.day} 起',
              style: TextStyle(fontSize: 12.5, color: sub),
            ),
          ),
        ],
      ),
    ));

    for (final key in weekKeys) {
      final items = weeks[key]!;
      final first = items.first.date;
      final last = items.last.date;
      final done = items.where((e) => e.checked).length;
      widgets.add(Padding(
        padding: const EdgeInsets.fromLTRB(3, 16, 3, 9),
        child: Row(
          children: [
            Text(
              '第 ${key + 1} 周',
              style: theme.textTheme.titleSmall?.copyWith(fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
            const SizedBox(width: 7),
            Text(
              '${first.month}.${first.day.toString().padLeft(2, '0')} – ${last.month}.${last.day.toString().padLeft(2, '0')}',
              style: TextStyle(fontSize: 11, color: sub.withValues(alpha: .9)),
            ),
            const Spacer(),
            Text('$done/${items.length}', style: TextStyle(fontSize: 11, color: sub)),
          ],
        ),
      ));
      for (final item in items) {
        final isToday = item.dayIndex == o.todayIndex;
        widgets.add(_DayRow(item: item, isToday: isToday, onTap: () => _showDay(context, item)));
      }
    }

    widgets.add(Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Text(
        '点任意一天看任务详情和视频',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 12, color: sub.withValues(alpha: .8)),
      ),
    ));

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: widgets,
    );
  }

  void _showDay(BuildContext context, OverviewItem item) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _DaySheet(item: item),
    );
  }
}

class _DayRow extends StatelessWidget {
  const _DayRow({required this.item, required this.isToday, required this.onTap});

  final OverviewItem item;
  final bool isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final sub = dark ? AppColors.darkSub : AppColors.lightSub;
    final done = item.checked;

    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Material(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: isToday
                  ? Border.all(color: AppColors.pine.withValues(alpha: .55), width: 1.4)
                  : Border.all(color: theme.colorScheme.onSurface.withValues(alpha: .05)),
            ),
            child: Row(
              children: [
                // 左侧天数 + 状态点
                SizedBox(
                  width: 38,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${item.dayIndex}',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: done ? AppColors.green : (isToday ? AppColors.pine : sub),
                          height: 1.1,
                        ),
                      ),
                      Text('天', style: TextStyle(fontSize: 9.5, color: sub.withValues(alpha: .8))),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.task.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.35,
                          color: done ? sub : theme.colorScheme.onSurface,
                          fontWeight: isToday ? FontWeight.w600 : FontWeight.w400,
                          decoration: done ? TextDecoration.lineThrough : null,
                          decorationColor: sub.withValues(alpha: .5),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${item.date.month}.${item.date.day.toString().padLeft(2, '0')} · '
                        '${item.task.episodeRange} · ${item.task.durationMin} 分钟',
                        style: TextStyle(fontSize: 11.5, color: sub.withValues(alpha: .85)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                done
                    ? const Icon(Icons.check_circle_rounded, size: 21, color: AppColors.green)
                    : isToday
                        ? Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.pine,
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: const Text('今天', style: TextStyle(fontSize: 10, color: Colors.white)),
                          )
                        : Icon(Icons.circle_outlined, size: 19, color: sub.withValues(alpha: .35)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DaySheet extends StatelessWidget {
  const _DaySheet({required this.item});
  final OverviewItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final sub = dark ? AppColors.darkSub : AppColors.lightSub;
    final task = item.task;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 4, 22, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  '第 ${item.dayIndex} 天',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(width: 8),
                Text(
                  '${item.date.month} 月 ${item.date.day} 日',
                  style: TextStyle(fontSize: 12.5, color: sub),
                ),
                const Spacer(),
                if (item.checked)
                  const Row(
                    children: [
                      Icon(Icons.check_circle_rounded, size: 16, color: AppColors.green),
                      SizedBox(width: 4),
                      Text('已完成', style: TextStyle(fontSize: 12, color: AppColors.green)),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(task.title, style: theme.textTheme.titleLarge?.copyWith(fontSize: 19, height: 1.4)),
            const SizedBox(height: 10),
            Text(
              '${task.chapter} · ${task.episodeRange} · 建议 ${task.durationMin} 分钟',
              style: TextStyle(fontSize: 13, color: sub),
            ),
            if (task.skipNote.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.gold.withValues(alpha: dark ? .12 : .13),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  task.skipNote,
                  style: TextStyle(fontSize: 12.5, height: 1.6, color: dark ? AppColors.darkText : const Color(0xFF5C4A20)),
                ),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: () async {
                  final uri = Uri.tryParse(task.videoUrl);
                  if (uri == null) return;
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.pine,
                  side: BorderSide(color: AppColors.pine.withValues(alpha: .4)),
                ),
                icon: const Icon(Icons.play_circle_outline_rounded, size: 19),
                label: const Text('去看这一天的视频'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

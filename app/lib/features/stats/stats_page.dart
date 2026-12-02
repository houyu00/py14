import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/models.dart';
import '../../providers.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/skeleton.dart';
import 'achievements.dart';

class StatsPage extends ConsumerWidget {
  const StatsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(statsProvider);
    final mistakeCount = ref.watch(mistakesProvider).valueOrNull?.length ?? 0;
    return RefreshIndicator(
      color: AppColors.pine,
      onRefresh: () async => ref.invalidate(statsProvider),
      child: async.when(
        loading: () => ListView(
          padding: const EdgeInsets.all(20),
          children: const [
            SkeletonBox(height: 76, radius: 14),
            SizedBox(height: 12),
            SkeletonBox(height: 150, radius: 16),
            SizedBox(height: 12),
            SkeletonBox(height: 120, radius: 16),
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
              action: FilledButton(onPressed: () => ref.invalidate(statsProvider), child: const Text('重试')),
            ),
          ],
        ),
        data: (result) => _StatsBody(stats: result.data, mistakeCount: mistakeCount),
      ),
    );
  }
}

class _StatsBody extends StatelessWidget {
  const _StatsBody({required this.stats, required this.mistakeCount});

  final Stats stats;
  final int mistakeCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final sub = dark ? AppColors.darkSub : AppColors.lightSub;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('进度', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Text('完成 ${stats.completed}/${stats.totalDays} 天', style: TextStyle(fontSize: 12.5, color: sub)),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _MetricsRow(stats: stats),
        const SizedBox(height: 12),
        _BadgeCard(stats: stats, mistakeCount: mistakeCount),
        const SizedBox(height: 12),
        _RhythmCard(stats: stats),
        const SizedBox(height: 12),
        _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _CardTitle('最近打卡'),
              const SizedBox(height: 10),
              if (stats.recent.isEmpty)
                Text('还没有打卡记录，完成第一天就会出现在这里。', style: TextStyle(fontSize: 12.5, color: sub))
              else
                ...stats.recent.take(5).map((r) => _RecentRow(r: r, sub: sub)),
            ],
          ),
        ),
      ],
    );
  }
}

class _MetricsRow extends StatelessWidget {
  const _MetricsRow({required this.stats});
  final Stats stats;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _Metric(
            value: '${stats.completionRate}',
            unit: '%',
            label: '完成率',
            color: AppColors.pine,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: _Metric(
            value: '${stats.streakDays}',
            unit: '天',
            label: stats.streakDays >= stats.bestStreak ? '当前连续' : '当前连续（最高 ${stats.bestStreak}）',
            color: AppColors.gold,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: _Metric(
            value: stats.hoursValue,
            unit: '小时',
            label: '累计学习',
            color: AppColors.green,
          ),
        ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.value, required this.unit, required this.label, required this.color});

  final String value;
  final String unit;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final sub = dark ? AppColors.darkSub : AppColors.lightSub;
    return Container(
      padding: const EdgeInsets.fromLTRB(13, 13, 11, 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(width: 18, height: 3, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 9),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(value, style: TextStyle(fontSize: 23, fontWeight: FontWeight.w700, color: theme.colorScheme.onSurface, height: 1)),
                const SizedBox(width: 2),
                Text(unit, style: TextStyle(fontSize: 10.5, color: sub)),
              ],
            ),
          ),
          const SizedBox(height: 5),
          Text(label, maxLines: 2, style: TextStyle(fontSize: 10.5, height: 1.3, color: sub)),
        ],
      ),
    );
  }
}

class _RhythmCard extends StatelessWidget {
  const _RhythmCard({required this.stats});
  final Stats stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final sub = dark ? AppColors.darkSub : AppColors.lightSub;
    final now = stats.thisWeekMinutes;
    final prev = stats.lastWeekMinutes;
    final maxV = [now, prev, 1].reduce((a, b) => a > b ? a : b);
    final maxM = stats.daily.fold<int>(1, (a, b) => b.minutes > a ? b.minutes : a);

    String delta() {
      if (prev == 0 && now == 0) return '本周还没开始，今天就可以记第一笔';
      if (prev == 0) return '上周没纪录，本周已投入 $now 分钟';
      final pct = ((now - prev) / prev * 100).round().abs();
      return (now - prev) >= 0 ? '比上周多 $pct%' : '比上周少 $pct%';
    }

    final up = now >= prev;

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardTitle('节奏', trailing: '${stats.activeDays} 天有学习'),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(child: _WeekBar(label: '上周', minutes: prev, max: maxV, color: AppColors.gray)),
              const SizedBox(width: 16),
              Expanded(child: _WeekBar(label: '本周', minutes: now, max: maxV, color: AppColors.pine)),
            ],
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              Icon(up ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                  size: 14, color: up ? AppColors.green : AppColors.clay),
              const SizedBox(width: 4),
              Expanded(child: Text(delta(), style: TextStyle(fontSize: 11.5, color: sub))),
            ],
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              for (final d in stats.daily)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Tooltip(
                      message: '${d.date.month}-${d.date.day} · ${d.minutes} 分钟',
                      child: Container(
                        height: 26,
                        decoration: BoxDecoration(
                          color: d.minutes == 0
                              ? theme.colorScheme.onSurface.withValues(alpha: .05)
                              : AppColors.pine.withValues(alpha: .25 + .75 * (d.minutes / maxM)),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '最长连续 ${stats.bestStreak} 天 · 有学习的天日均 '
            '${stats.activeDays == 0 ? 0 : (stats.totalMinutes / stats.activeDays).round()} 分钟',
            style: TextStyle(fontSize: 11, color: sub),
          ),
        ],
      ),
    );
  }
}

class _WeekBar extends StatelessWidget {
  const _WeekBar({required this.label, required this.minutes, required this.max, required this.color});

  final String label;
  final int minutes;
  final int max;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final sub = dark ? AppColors.darkSub : AppColors.lightSub;
    final v = (minutes / max).clamp(0.0, 1.0);
    final text = minutes >= 60 ? '${(minutes / 60).toStringAsFixed(1)} 小时' : '$minutes 分钟';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(label, style: TextStyle(fontSize: 11.5, color: sub)),
            const Spacer(),
            Text(text, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: LinearProgressIndicator(
            value: v,
            minHeight: 7,
            backgroundColor: theme.colorScheme.onSurface.withValues(alpha: .05),
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    );
  }
}

class _BadgeCard extends StatelessWidget {
  const _BadgeCard({required this.stats, required this.mistakeCount});
  final Stats stats;
  final int mistakeCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final sub = dark ? AppColors.darkSub : AppColors.lightSub;
    final badges = buildAchievements(stats, mistakes: mistakeCount);
    final unlocked = badges.where((b) => b.unlocked).length;

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardTitle('徽章', trailing: '$unlocked/${badges.length}'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 9,
            runSpacing: 9,
            children: [
              for (final b in badges)
                Container(
                  width: 76,
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                  decoration: BoxDecoration(
                    color: b.unlocked
                        ? AppColors.gold.withValues(alpha: dark ? .16 : .14)
                        : theme.colorScheme.onSurface.withValues(alpha: .04),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Opacity(
                        opacity: b.unlocked ? 1 : .35,
                        child: Text(b.icon, style: const TextStyle(fontSize: 21)),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        b.title,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 10.5,
                          height: 1.25,
                          fontWeight: b.unlocked ? FontWeight.w600 : FontWeight.w400,
                          color: b.unlocked ? theme.colorScheme.onSurface : sub,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        b.unlocked ? '已解锁' : b.hint,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        style: TextStyle(fontSize: 8.5, height: 1.2, color: sub.withValues(alpha: .85)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RecentRow extends StatelessWidget {
  const _RecentRow({required this.r, required this.sub});
  final RecentCheckin r;
  final Color sub;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 5),
            width: 7,
            height: 7,
            decoration: const BoxDecoration(color: AppColors.gold, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
                const SizedBox(height: 2),
                Text(
                  '第 ${r.dayIndex} 天 · ${r.minutesSpent} 分钟 · ${r.doneAt.month}-${r.doneAt.day} '
                  '${r.doneAt.hour.toString().padLeft(2, '0')}:${r.doneAt.minute.toString().padLeft(2, '0')}',
                  style: TextStyle(fontSize: 11, color: sub),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: child,
    );
  }
}

class _CardTitle extends StatelessWidget {
  const _CardTitle(this.text, {this.trailing});
  final String text;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final sub = dark ? AppColors.darkSub : AppColors.lightSub;
    return Row(
      children: [
        Text(text, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
        const Spacer(),
        if (trailing != null) Text(trailing!, style: TextStyle(fontSize: 11, color: sub)),
      ],
    );
  }
}

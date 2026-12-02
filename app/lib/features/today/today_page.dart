import 'dart:async';
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/models/models.dart';
import '../../providers.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/skeleton.dart';
import 'minutes_sheet.dart';

class TodayPage extends ConsumerWidget {
  const TodayPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(todayControllerProvider);
    return RefreshIndicator(
      color: AppColors.pine,
      onRefresh: () => ref.read(todayControllerProvider.notifier).refresh(),
      child: async.when(
        loading: () => const _TodaySkeleton(),
        error: (e, _) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const OfflineBanner(),
            const SizedBox(height: 60),
            EmptyState(
              icon: Icons.wifi_off_rounded,
              text: e.toString(),
              action: FilledButton(
                onPressed: () => ref.read(todayControllerProvider.notifier).refresh(),
                child: const Text('重试'),
              ),
            ),
          ],
        ),
        data: (state) => _TodayBody(state: state),
      ),
    );
  }
}

class _TodayBody extends ConsumerStatefulWidget {
  const _TodayBody({required this.state});
  final TodayState state;

  @override
  ConsumerState<_TodayBody> createState() => _TodayBodyState();
}

class _TodayBodyState extends ConsumerState<_TodayBody> {
  Timer? _ticker;
  DateTime? _startedAt;
  Duration _elapsed = Duration.zero;

  int get _elapsedMinutes {
    final m = (_elapsed.inSeconds / 60).round();
    if (m < 1) return 1;
    return m > 600 ? 600 : m;
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _startTimer() {
    setState(() {
      _startedAt = DateTime.now();
      _elapsed = Duration.zero;
    });
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      final started = _startedAt;
      if (started == null) return;
      setState(() => _elapsed = DateTime.now().difference(started));
    });
  }

  void _stopTimer() {
    _ticker?.cancel();
    _ticker = null;
    setState(() => _startedAt = null);
  }

  Future<void> _checkin(Today today) async {
    final running = _startedAt != null;
    int minutes;
    if (running && _elapsedMinutes >= 1) {
      minutes = _elapsedMinutes;
    } else {
      final picked = await showMinutesSheet(context, today.task.durationMin);
      if (picked == null) return;
      minutes = picked;
    }
    if (!mounted) return;
    try {
      await ref.read(todayControllerProvider.notifier).checkin(minutes);
      _stopTimer();
      if (!mounted) return;
      showToast(context, '打卡完成，${minutes} 分钟');
    } catch (e) {
      if (!mounted) return;
      showNetworkToast(context, e);
    }
  }

  Future<void> _undo(Today today) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('撤销今天的打卡？'),
        content: const Text('会留在记录里删掉这条，可以重新打卡。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('撤销', style: TextStyle(color: AppColors.clay)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ref.read(todayControllerProvider.notifier).undo();
      if (!mounted) return;
      showToast(context, '已撤销');
    } catch (e) {
      if (!mounted) return;
      showNetworkToast(context, e);
    }
  }

  Future<void> _openVideo(Today today) async {
    final uri = Uri.tryParse(today.task.videoUrl);
    if (uri == null) {
      showToast(context, '没有可用的视频链接');
      return;
    }
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) showToast(context, '打不开浏览器，链接已复制不了');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = widget.state;
    final t = state.data;
    final task = t.task;
    final dark = theme.brightness == Brightness.dark;
    final sub = dark ? AppColors.darkSub : AppColors.lightSub;
    final running = _startedAt != null;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
      children: [
        if (state.offline) const OfflineBanner(),
        // 头部：天数说话，其他都收起来
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              t.finished ? '毕业了' : '第 ${t.dayIndex} 天',
              style: theme.textTheme.headlineMedium?.copyWith(
                fontSize: 32,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text('/ ${t.totalDays} 天', style: TextStyle(fontSize: 13, color: sub)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: t.dayIndex / t.totalDays,
            minHeight: 6,
            backgroundColor: theme.colorScheme.onSurface.withValues(alpha: 0.07),
            valueColor: const AlwaysStoppedAnimation(AppColors.pine),
          ),
        ),
        const SizedBox(height: 24),

        // 主卡：只有标题 + 一个主按钮
        Container(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(AppTheme.radius + 4),
            boxShadow: [
              BoxShadow(
                color: AppColors.pine.withValues(alpha: dark ? .25 : .06),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _Chip(text: task.chapter.isEmpty ? '第 ${task.dayIndex} 天' : task.chapter),
                  const SizedBox(width: 8),
                  _Chip(text: '${task.durationMin} 分钟', muted: true),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                task.title,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontSize: 22,
                  height: 1.45,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                task.episodeRange.isEmpty ? '按进度学完今天的部分' : '对应视频 ${task.episodeRange}',
                style: TextStyle(fontSize: 13, color: sub),
              ),
              const SizedBox(height: 20),

              // 计时器：学的时候点一下，打卡自动带时长
              _TimerRow(
                running: running,
                elapsed: _elapsed,
                onStart: _startTimer,
                onStop: _stopTimer,
              ),
              const SizedBox(height: 16),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: t.checked
                    ? OutlinedButton.icon(
                        onPressed: state.busy ? null : () => _undo(t),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.green, width: 1.4),
                          foregroundColor: AppColors.green,
                          backgroundColor: AppColors.green.withValues(alpha: .08),
                        ),
                        icon: const Icon(Icons.check_circle_rounded, size: 20),
                        label: const Text('今天已完成 · 长按或点这里撤销'),
                      )
                    : FilledButton(
                        onPressed: state.busy ? null : () => _checkin(t),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.pine,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: state.busy
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                              )
                            : const Text('完成打卡', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      ),
              ),
              TextButton(
                onPressed: () => _openVideo(t),
                style: TextButton.styleFrom(foregroundColor: AppColors.pine),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('去看视频'),
                    SizedBox(width: 2),
                    Icon(Icons.north_east_rounded, size: 15),
                  ],
                ),
              ),
            ],
          ),
        ),

        if (task.skipNote.isNotEmpty) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.gold.withValues(alpha: dark ? .12 : .13),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.lightbulb_outline_rounded, size: 17, color: AppColors.gold),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    task.skipNote,
                    style: TextStyle(fontSize: 12.5, height: 1.6, color: dark ? AppColors.darkText : const Color(0xFF5C4A20)),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 18),
        Text(
          '学完点打卡，14 天后回看会很有成就感。',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: sub.withValues(alpha: .8)),
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.text, this.muted = false});
  final String text;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final color = muted ? (dark ? AppColors.darkSub : AppColors.lightSub) : AppColors.pine;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: muted
            ? theme.colorScheme.onSurface.withValues(alpha: .05)
            : AppColors.pine.withValues(alpha: dark ? .22 : .09),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(text, style: TextStyle(fontSize: 11.5, color: color, fontWeight: FontWeight.w500)),
    );
  }
}

class _TimerRow extends StatelessWidget {
  const _TimerRow({
    required this.running,
    required this.elapsed,
    required this.onStart,
    required this.onStop,
  });

  final bool running;
  final Duration elapsed;
  final VoidCallback onStart;
  final VoidCallback onStop;

  String get _label {
    final h = elapsed.inHours;
    final m = elapsed.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = elapsed.inSeconds.remainder(60).toString().padLeft(2, '0');
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final sub = dark ? AppColors.darkSub : AppColors.lightSub;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: theme.colorScheme.onSurface.withValues(alpha: .035),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(running ? Icons.timer_rounded : Icons.timer_outlined, size: 18, color: AppColors.pine),
          const SizedBox(width: 9),
          Text(
            running ? '学习中 $_label' : (elapsed.inSeconds > 0 ? '本次 $_label' : '开始计时，学多久记多久'),
            style: TextStyle(
              fontSize: 13,
              color: running ? AppColors.pine : sub,
              fontWeight: running ? FontWeight.w600 : FontWeight.w400,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const Spacer(),
          if (running)
            TextButton(
              onPressed: onStop,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.clay,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('结束', style: TextStyle(fontSize: 12.5)),
            )
          else
            TextButton(
              onPressed: onStart,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.pine,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('开始', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
            ),
        ],
      ),
    );
  }
}

class _TodaySkeleton extends StatelessWidget {
  const _TodaySkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
      children: [
        const DelayedSkeleton(
          child: SizedBox(
            width: 120,
            height: 34,
            child: SkeletonBox(),
          ),
        ),
        const SizedBox(height: 22),
        DelayedSkeleton(
          child: Container(
            height: 300,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(AppTheme.radius),
            ),
            child: const Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(height: 18, width: 90),
                  SizedBox(height: 18),
                  SkeletonBox(height: 26),
                  SizedBox(height: 10),
                  SkeletonBox(height: 26, width: 200),
                  Spacer(),
                  SkeletonBox(height: 50),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

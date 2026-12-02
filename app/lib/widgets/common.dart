import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

void showToast(BuildContext context, String message, {VoidCallback? onRetry}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(SnackBar(
    content: Text(message),
    duration: const Duration(seconds: 3),
    action: onRetry == null ? null : SnackBarAction(label: '重试', textColor: AppColors.gold, onPressed: onRetry),
  ));
}

/// 统一的网络错误文案
void showNetworkToast(BuildContext context, {VoidCallback? onRetry}) =>
    showToast(context, '网络开小差了，请重试', onRetry: onRetry);

class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key, this.cachedAt});
  final DateTime? cachedAt;

  @override
  Widget build(BuildContext context) {
    final time = cachedAt == null
        ? ''
        : ' · 缓存于 ${cachedAt!.month}/${cachedAt!.day} ${cachedAt!.hour.toString().padLeft(2, '0')}:${cachedAt!.minute.toString().padLeft(2, '0')}';
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.gold.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(children: [
        const Icon(Icons.cloud_off_rounded, size: 16, color: Color(0xFF8A6D10)),
        const SizedBox(width: 8),
        Expanded(
          child: Text('离线模式，显示上次的数据$time',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFF8A6D10))),
        ),
      ]),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.text, this.icon = Icons.inbox_rounded, this.action});
  final String text;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.45);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 44, color: muted),
          const SizedBox(height: 12),
          Text(text, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: muted)),
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 4),
      child: Row(
        children: [
          Text(text, style: Theme.of(context).textTheme.titleMedium),
          const Spacer(),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

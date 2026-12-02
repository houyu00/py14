import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// 打卡前确认实际用时。返回 null 表示取消。
Future<int?> showMinutesSheet(BuildContext context, int defaultMinutes) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => _MinutesSheet(defaultMinutes: defaultMinutes),
  );
}

class _MinutesSheet extends StatefulWidget {
  const _MinutesSheet({required this.defaultMinutes});
  final int defaultMinutes;

  @override
  State<_MinutesSheet> createState() => _MinutesSheetState();
}

class _MinutesSheetState extends State<_MinutesSheet> {
  late double _value = widget.defaultMinutes.clamp(10, 180).toDouble();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('今天学了多久？', style: theme.textTheme.titleLarge),
              const SizedBox(height: 6),
              Text('记个大概时长就行，统计里会用到。', style: theme.textTheme.bodySmall),
              const SizedBox(height: 24),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text('${_value.round()}', style: theme.textTheme.titleLarge?.copyWith(fontSize: 40, color: AppColors.wine)),
                  const SizedBox(width: 4),
                  Text('分钟', style: theme.textTheme.bodyMedium),
                ],
              ),
              Slider(
                value: _value,
                min: 5,
                max: 180,
                divisions: 35,
                activeColor: AppColors.wine,
                label: '${_value.round()} 分钟',
                onChanged: (v) => setState(() => _value = v),
              ),
              Row(
                children: [
                  for (final m in [30, 60, 90])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text('$m'),
                        selected: _value.round() == m,
                        onSelected: (_) => setState(() => _value = m.toDouble()),
                      ),
                    ),
                  const Spacer(),
                  Text('预计 ${widget.defaultMinutes} 分钟', style: theme.textTheme.bodySmall),
                ],
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => Navigator.pop(context, _value.round()),
                child: const Text('确认打卡'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

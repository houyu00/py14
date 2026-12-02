import 'package:flutter/material.dart';

/// 骨架屏：请求超过 400ms 才显示，避免一闪。
class SkeletonBox extends StatefulWidget {
  const SkeletonBox({super.key, this.height = 16, this.width = double.infinity, this.radius = 8});
  final double height;
  final double width;
  final double radius;

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.06);
    final highlight = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.12);
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Container(
        height: widget.height,
        width: widget.width,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.radius),
          color: Color.lerp(base, highlight, _c.value),
        ),
      ),
    );
  }
}

/// 只在 400ms 之后才把 loading 变成骨架，之前显示旧内容。
class DelayedSkeleton extends StatefulWidget {
  const DelayedSkeleton({super.key, required this.loading, required this.child, required this.skeleton});
  final bool loading;
  final Widget child;
  final Widget skeleton;

  @override
  State<DelayedSkeleton> createState() => _DelayedSkeletonState();
}

class _DelayedSkeletonState extends State<DelayedSkeleton> {
  bool _show = false;

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  @override
  void didUpdateWidget(covariant DelayedSkeleton old) {
    super.didUpdateWidget(old);
    if (old.loading != widget.loading) _schedule();
  }

  void _schedule() {
    if (!widget.loading) {
      _show = false;
      return;
    }
    _show = false;
    Future.delayed(const Duration(milliseconds: 400), () {
      if (mounted && widget.loading) setState(() => _show = true);
    });
  }

  @override
  Widget build(BuildContext context) => _show ? widget.skeleton : widget.child;
}

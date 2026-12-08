import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;

import '../../app/theme/app_colors.dart';

enum _Phase { idle, pulling, refreshing, done, hiding }

/// Pull-to-refresh که روی اپ‌بار (بالاترین لایه) نمایش داده می‌شود.
/// [child] باید Scaffold صفحه باشد و اسکرول اصلی آن physics از نوع
/// Bouncing داشته باشد.
class PullToRefresh extends StatefulWidget {
  const PullToRefresh(
      {super.key, required this.child, required this.onRefresh});

  final Widget child;
  final Future<void> Function() onRefresh;

  @override
  State<PullToRefresh> createState() => _PullToRefreshState();
}

class _PullToRefreshState extends State<PullToRefresh>
    with SingleTickerProviderStateMixin {
  static const _threshold = 72.0;
  static const _size = 46.0;
  static const _restTop = 14.0;

  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  _Phase _phase = _Phase.idle;
  double _pull = 0;

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    if (_phase == _Phase.refreshing ||
        _phase == _Phase.done ||
        _phase == _Phase.hiding) {
      return false;
    }

    // لحظهٔ رها کردن انگشت
    if (n is UserScrollNotification) {
      if (n.direction == ScrollDirection.idle &&
          _phase == _Phase.pulling &&
          _pull >= _threshold) {
        _start();
      }
      return false;
    }

    if (n is ScrollUpdateNotification || n is OverscrollNotification) {
      final px = n.metrics.pixels;
      final pull = px < 0 ? -px : 0.0;
      if (pull != _pull) {
        setState(() {
          _pull = pull;
          _phase = pull > 0 ? _Phase.pulling : _Phase.idle;
        });
      }
    }
    return false;
  }

  Future<void> _start() async {
    setState(() => _phase = _Phase.refreshing);
    _anim.repeat();
    final started = DateTime.now();
    try {
      await widget.onRefresh();
    } catch (_) {}
    // حداقل زمان نمایش تا انیمیشن دیده شود
    final left =
        const Duration(milliseconds: 900) - DateTime.now().difference(started);
    if (left > Duration.zero) await Future<void>.delayed(left);
    if (!mounted) return;

    _anim.stop();
    setState(() => _phase = _Phase.done);
    await Future<void>.delayed(const Duration(milliseconds: 650));
    if (!mounted) return;

    setState(() => _phase = _Phase.hiding);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;
    setState(() {
      _phase = _Phase.idle;
      _pull = 0;
    });
  }

  Widget _badge(double progress) {
    final refreshing = _phase == _Phase.refreshing;
    final done = _phase == _Phase.done;

    final Widget icon;
    if (done) {
      icon = TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 450),
        curve: Curves.elasticOut,
        builder: (_, v, child) => Transform.scale(scale: v, child: child),
        child:
            const Icon(Icons.check_rounded, color: AppColors.success, size: 24),
      );
    } else if (refreshing) {
      // کیک وسط حلقهٔ چرخان، با ضرباندن ملایم
      icon = AnimatedBuilder(
        animation: _anim,
        builder: (_, child) => Transform.scale(
          scale: 1 + 0.12 * math.sin(_anim.value * 2 * math.pi),
          child: child,
        ),
        child:
            const Icon(Icons.cake_rounded, color: AppColors.charcoal, size: 20),
      );
    } else {
      icon = Transform.rotate(
        angle: progress * math.pi * 3,
        child: const Icon(Icons.refresh_rounded,
            color: AppColors.charcoal, size: 22),
      );
    }

    return Container(
      width: _size,
      height: _size,
      decoration: BoxDecoration(
        color: AppColors.white,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.charcoal.withValues(alpha: 0.18),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: _size - 8,
            height: _size - 8,
            child: CircularProgressIndicator(
              value: refreshing ? null : (done ? 1 : progress),
              strokeWidth: 3,
              color: done ? AppColors.success : AppColors.pink,
              backgroundColor: AppColors.border,
            ),
          ),
          icon,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final safeTop = MediaQuery.paddingOf(context).top;
    final progress = (_pull / _threshold).clamp(0.0, 1.0);

    final double top = switch (_phase) {
      _Phase.idle || _Phase.hiding => -(_size + 24),
      _Phase.pulling => safeTop + (-_size + (_restTop + _size) * progress),
      _Phase.refreshing || _Phase.done => safeTop + _restTop,
    };

    return Stack(
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: widget.child,
        ),
        if (_phase != _Phase.idle)
          AnimatedPositioned(
            duration: _phase == _Phase.pulling
                ? Duration.zero
                : const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            top: top,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Center(child: _badge(progress)),
            ),
          ),
      ],
    );
  }
}

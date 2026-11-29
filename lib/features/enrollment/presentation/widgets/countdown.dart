import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/widgets/ltr_text.dart';

/// Live HH:MM:SS countdown. Calls [onExpired] once when time runs out so the
/// screen can refresh (the repository then marks the enrollment EXPIRED).
class Countdown extends StatefulWidget {
  const Countdown({
    super.key,
    required this.until,
    required this.now,
    this.onExpired,
    this.style,
  });

  final DateTime until;
  final DateTime Function() now;
  final VoidCallback? onExpired;
  final TextStyle? style;

  @override
  State<Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<Countdown> {
  Timer? _timer;
  bool _fired = false;

  Duration get _remaining => widget.until.difference(widget.now());

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    if (!mounted) return;
    if (_remaining <= Duration.zero) {
      _timer?.cancel();
      if (!_fired) {
        _fired = true;
        widget.onExpired?.call();
      }
    }
    setState(() {});
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _two(int n) => n.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final r = _remaining;
    if (r <= Duration.zero) {
      return Text('مهلت به پایان رسید', style: widget.style);
    }
    final text = '${_two(r.inHours)}:${_two(r.inMinutes % 60)}:${_two(r.inSeconds % 60)}';
    return Semantics(
      label: 'زمان باقی‌مانده',
      child: LtrText(text, style: widget.style),
    );
  }
}

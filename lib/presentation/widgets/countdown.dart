import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/formatters.dart';

/// Live countdown to [deadline], updating every second.
class CountdownLabel extends StatefulWidget {
  /// Creates a countdown label.
  const CountdownLabel({super.key, required this.deadline, this.style});

  /// Target time.
  final DateTime deadline;

  /// Text style override.
  final TextStyle? style;

  @override
  State<CountdownLabel> createState() => _CountdownLabelState();
}

class _CountdownLabelState extends State<CountdownLabel> {
  Timer? _timer;
  Duration _remaining = Duration.zero;

  @override
  void initState() {
    super.initState();
    _tick();
    _timer = Timer.periodic(const Duration(seconds: 1), (Timer timer) => _tick());
  }

  void _tick() {
    final Duration next = widget.deadline.difference(DateTime.now());
    if (mounted) {
      setState(() => _remaining = next);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool overdue = _remaining.isNegative;
    return Text(
      overdue ? 'Proof window closed' : 'Proof due in ${SapMoney.countdown(_remaining)}',
      style: widget.style ??
          TextStyle(
            color: overdue ? const Color(0xFFC62828) : const Color(0xFFE65100),
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
    );
  }
}

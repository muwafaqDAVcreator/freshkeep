import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// CUSTOM COMPONENT: an animated circular gauge drawn with [CustomPainter].
///
/// [value] is 0..1. The arc colour moves from red (0) through amber to green
/// (1) so users can read freshness at a glance. Used for single pantry items
/// (days left) and for the dashboard "pantry health" score.
class FreshnessRing extends StatelessWidget {
  const FreshnessRing({super.key, required this.value, this.size = 48, this.strokeWidth = 5, this.center, this.semanticsLabel});

  final double value;
  final double size;
  final double strokeWidth;
  final Widget? center;
  final String? semanticsLabel;

  static Color colorFor(double v) {
    if (v <= 0) return AppTheme.danger;
    if (v < 0.5) return Color.lerp(AppTheme.danger, AppTheme.warning, v * 2)!;
    return Color.lerp(AppTheme.warning, AppTheme.fresh, (v - 0.5) * 2)!;
  }

  @override
  Widget build(BuildContext context) {
    final track = Theme.of(context).colorScheme.surfaceContainerHighest;
    return Semantics(
      label: semanticsLabel ?? 'Freshness ${(value * 100).round()} percent',
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (context, v, child) => SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _RingPainter(value: v, color: colorFor(v), track: track, strokeWidth: strokeWidth),
            child: Center(child: child),
          ),
        ),
        child: center,
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.value, required this.color, required this.track, required this.strokeWidth});

  final double value;
  final Color color;
  final Color track;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(strokeWidth / 2);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(arcRect, 0, math.pi * 2, false, base..color = track);
    if (value > 0) {
      // Always draw a tiny dot so "expired" still shows a red cap.
      final sweep = math.max(value, 0.02) * math.pi * 2;
      canvas.drawArc(arcRect, -math.pi / 2, sweep, false, base..color = color);
    } else {
      canvas.drawArc(arcRect, -math.pi / 2, 0.15, false, base..color = AppTheme.danger);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value || old.color != color || old.track != track || old.strokeWidth != strokeWidth;
}

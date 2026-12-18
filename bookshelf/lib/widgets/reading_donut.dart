//ignore_for_file: deprecated_member_use
import 'dart:math';
import 'package:flutter/material.dart';
import '../models/reading_status.dart';

class ReadingDonut extends StatefulWidget {
  final Map<ReadingStatus, int> counts;

  const ReadingDonut({super.key, required this.counts});

  @override
  State<ReadingDonut> createState() => _ReadingDonutState();
}

class _ReadingDonutState extends State<ReadingDonut>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _progress;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _progress = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _controller.forward();
  }

  @override
  void didUpdateWidget(covariant ReadingDonut oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.counts != widget.counts) {
      _controller.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final total = widget.counts.values.fold<int>(0, (sum, c) => sum + c);

    final segmentColors = {
      ReadingStatus.finished: colors.primary,
      ReadingStatus.reading: colors.tertiary,
      ReadingStatus.planned: colors.secondary,
      ReadingStatus.abandoned: colors.error,
    };

    return Column(
      children: [
        RepaintBoundary(
          child: SizedBox(
            width: 200,
            height: 200,
            child: AnimatedBuilder(
              animation: _progress,
              builder: (context, child) {
                return CustomPaint(
                  painter: _DonutPainter(
                    counts: widget.counts,
                    colors: segmentColors,
                    emptyColor: colors.surfaceContainerHighest,
                    progress: _progress.value,
                  ),
                  child: child,
                );
              },
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('$total', style: textTheme.headlineMedium),
                    Text(
                      'книг',
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: ReadingStatus.values.map((status) {
            final count = widget.counts[status] ?? 0;
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: segmentColors[status],
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text('${status.label}: $count', style: textTheme.bodySmall),
              ],
            );
          }).toList(),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}

class _DonutPainter extends CustomPainter {
  final Map<ReadingStatus, int> counts;
  final Map<ReadingStatus, Color> colors;
  final Color emptyColor;
  final double progress;

  _DonutPainter({
    required this.counts,
    required this.colors,
    required this.emptyColor,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final total = counts.values.fold<int>(0, (sum, c) => sum + c);
    final center = Offset(size.width / 2, size.height / 2);
    const strokeWidth = 24.0;
    final radius = (min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final bgPaint = Paint()
      ..color = emptyColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawArc(rect, 0, 2 * pi, false, bgPaint);

    if (total == 0) return;

    var startAngle = -pi / 2;
    const gap = 0.03;

    for (final status in ReadingStatus.values) {
      final count = counts[status] ?? 0;
      if (count == 0) continue;

      final fullSweep = (count / total) * 2 * pi;
      final sweep = max(0.0, fullSweep * progress - gap);

      final paint = Paint()
        ..color = colors[status]!
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;

      canvas.drawArc(rect, startAngle + gap / 2, sweep, false, paint);
      startAngle += fullSweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.counts != counts;
  }
}

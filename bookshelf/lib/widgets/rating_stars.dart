//ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

class RatingStars extends StatefulWidget {
  final double? rating;
  final ValueChanged<double> onChanged;

  const RatingStars({
    super.key,
    required this.rating,
    required this.onChanged,
  });

  @override
  State<RatingStars> createState() => _RatingStarsState();
}

class _RatingStarsState extends State<RatingStars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  int _animatingIndex = -1;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _scale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 1.35)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 40,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.35, end: 1.0)
            .chain(CurveTween(curve: Curves.elasticOut)),
        weight: 60,
      ),
    ]).animate(_controller);
  }

  void _onStarTap(int index) {
    setState(() => _animatingIndex = index);
    _controller.forward(from: 0);
    widget.onChanged(index + 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final current = (widget.rating ?? 0).round();
    final primary = Theme.of(context).colorScheme.primary;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final filled = index < current;
        final star = Icon(
          filled ? Icons.star : Icons.star_border,
          color: filled ? Colors.amber : primary.withValues(alpha: 0.5),
          size: 32,
        );

        return IconButton(
          onPressed: () => _onStarTap(index),
          icon: _animatingIndex == index
              ? ScaleTransition(scale: _scale, child: star)
              : star,
        );
      }),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}

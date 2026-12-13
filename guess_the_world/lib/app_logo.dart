import 'dart:math';

import 'package:flutter/material.dart';
import 'app_theme.dart';

/// The app's logo: a row of letter tiles spelling "WO?D".
///
/// When [progress] is given, the tiles flip in one after another as it runs
/// from 0 to 1; without it they are shown at rest.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.progress, this.tileSize = 52});

  final Animation<double>? progress;
  final double tileSize;

  static const _letters = ['W', 'O', '?', 'D'];

  @override
  Widget build(BuildContext context) {
    final progress = this.progress;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < _letters.length; i++)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: tileSize * 0.08),
            child: progress == null
                ? _buildTile(_letters[i])
                : _FlipIn(
                    animation: CurvedAnimation(
                      parent: progress,
                      curve: Interval(i * 0.12, i * 0.12 + 0.4, curve: Curves.easeOutBack),
                    ),
                    child: _buildTile(_letters[i]),
                  ),
          ),
      ],
    );
  }

  Widget _buildTile(String letter) {
    final mystery = letter == '?';
    return Container(
      width: tileSize,
      height: tileSize * 1.15,
      decoration: BoxDecoration(
        color: mystery ? AppColors.amber : Colors.white,
        borderRadius: BorderRadius.circular(tileSize * 0.26),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: tileSize * 0.2,
            offset: Offset(0, tileSize * 0.08),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        letter,
        style: TextStyle(
          fontSize: tileSize * 0.52,
          fontWeight: FontWeight.w800,
          color: mystery ? Colors.white : AppColors.indigo,
        ),
      ),
    );
  }
}

/// Scales a tile up while turning it to face the viewer.
class _FlipIn extends AnimatedWidget {
  const _FlipIn({required Animation<double> animation, required this.child})
      : super(listenable: animation);

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = (listenable as Animation<double>).value;
    return Opacity(
      opacity: t.clamp(0.0, 1.0),
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.002)
          ..rotateY((1 - t) * pi / 2)
          ..scaleByDouble(0.6 + 0.4 * t, 0.6 + 0.4 * t, 1, 1),
        child: child,
      ),
    );
  }
}

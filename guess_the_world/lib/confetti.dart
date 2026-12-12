import 'dart:math';

import 'package:flutter/material.dart';

/// A single burst of falling confetti that fills its parent.
class Confetti extends StatefulWidget {
  const Confetti({super.key});

  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  )..forward();
  final List<_Piece> _pieces = List.generate(90, (_) => _Piece(Random()));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: _ConfettiPainter(_pieces, _controller),
        size: Size.infinite,
      ),
    );
  }
}

class _Piece {
  _Piece(Random random)
      : x = random.nextDouble(),
        delay = random.nextDouble() * 0.35,
        sway = 10 + random.nextDouble() * 25,
        spin = 4 + random.nextDouble() * 10,
        size = 6 + random.nextDouble() * 6,
        color = Colors.primaries[random.nextInt(Colors.primaries.length)];

  final double x;
  final double delay;
  final double sway;
  final double spin;
  final double size;
  final Color color;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.pieces, this.progress) : super(repaint: progress);

  final List<_Piece> pieces;
  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (final piece in pieces) {
      // Each piece starts a little later than the last and ends off screen.
      final t = (progress.value - piece.delay) / (1 - piece.delay);
      if (t <= 0 || t >= 1) continue;
      canvas.save();
      canvas.translate(
        piece.x * size.width + sin(t * 8 + piece.spin) * piece.sway,
        t * (size.height + 40) - 20,
      );
      canvas.rotate(t * piece.spin);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: piece.size, height: piece.size * 0.6),
        paint..color = piece.color,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter oldDelegate) => oldDelegate.pieces != pieces;
}

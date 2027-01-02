import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

class BauhausLiquidAnimation extends StatefulWidget {
  final double height;
  final double yOffset;
  final Color? backColor;
  final Color? frontColor;
  final Color? strokeColor;

  const BauhausLiquidAnimation({
    super.key,
    this.height = 200,
    this.yOffset = 20,
    this.backColor,
    this.frontColor,
    this.strokeColor,
  });

  @override
  State<BauhausLiquidAnimation> createState() => _BauhausLiquidAnimationState();
}

class _BauhausLiquidAnimationState extends State<BauhausLiquidAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    // Original duration: 12000ms. Slowed down to 20000ms as requested.
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 20000),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final back = widget.backColor ?? t.cobalt;
    final front = widget.frontColor ?? t.lime;
    final stroke = widget.strokeColor ?? t.line;

    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return CustomPaint(
            painter: _BauhausLiquidPainter(
              animationValue: _controller.value,
              primaryColor: back,
              secondaryColor: front,
              strokeColor: stroke,
              yOffset: widget.yOffset,
            ),
          );
        },
      ),
    );
  }
}

class _BauhausLiquidPainter extends CustomPainter {
  final double animationValue;
  final Color primaryColor;
  final Color secondaryColor;
  final Color strokeColor;
  final double yOffset;

  _BauhausLiquidPainter({
    required this.animationValue,
    required this.primaryColor,
    required this.secondaryColor,
    required this.strokeColor,
    required this.yOffset,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Paints
    final paintFillBack = Paint()
      ..color = primaryColor
      ..style = PaintingStyle.fill;

    final paintFillFront = Paint()
      ..color = secondaryColor
      ..style = PaintingStyle.fill;

    final paintStroke = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    // Time-based factor from original code: time = ctrl.value * 2 * pi
    final double time = animationValue * math.pi * 2;
    // waveWidth = pi / 240
    // waveHeight = 15.0
    // waveSpeed = time * 15
    final double waveWidth = math.pi / 240;
    final double waveHeight = 12.0;
    final double waveSpeed = time * 15;

    // --- Back Wave (Secondary) ---
    // In original: "Secondary wave... offset phase? ... 0.3 amplitude factor?"
    // Actually original code combined two sines into ONE wave.
    // "Combined wave = sin(...) + sin(...) * 0.3"
    // And it drew TWO such waves?
    // "WaveAnimation(..., yOffset: 40) ... Positioned(..., WaveAnimation(..., yOffset: 30))"
    // So there were TWO separate widgets stacked.
    // Here we will draw two paths in one painter for efficiency.

    // Path 1 (Back Wave): Matches the "lower" one (yOffset 40)
    // We'll give it a slightly different phase or speed to distinguish it.
    // Or just replicate the stacking logic by drawing two paths with offsets.

    // Wave 1 (Back)
    final backPoints = _createWavePoints(
      size,
      waveWidth,
      waveHeight,
      waveSpeed,
      yOffset + 5, // Reduced offset to keep waves closer together
    );
    canvas.drawPath(_createFillPath(size, backPoints), paintFillBack);
    canvas.drawPath(_createStrokePath(backPoints), paintStroke);

    // Wave 2 (Front)
    final frontPoints = _createWavePoints(
      size,
      waveWidth,
      waveHeight,
      waveSpeed + 1.5, // Phase shift
      yOffset,
    );
    canvas.drawPath(_createFillPath(size, frontPoints), paintFillFront);
    canvas.drawPath(_createStrokePath(frontPoints), paintStroke);
  }

  List<Offset> _createWavePoints(
    Size size,
    double waveWidth,
    double waveHeight,
    double waveSpeed,
    double verticalShift,
  ) {
    final List<Offset> points = [];
    for (double i = 0; i <= size.width; i += 2) {
      final double primary = math.sin((i * waveWidth) + waveSpeed);
      final double secondary =
          math.sin((i * waveWidth * 1.3) + (waveSpeed * 0.7)) * 0.3;
      points.add(Offset(i, (primary + secondary) * waveHeight + verticalShift));
    }

    // Ensure the final point at exactly size.width is added to close the gap.
    final double endX = size.width;
    final double primary = math.sin((endX * waveWidth) + waveSpeed);
    final double secondary =
        math.sin((endX * waveWidth * 1.3) + (waveSpeed * 0.7)) * 0.3;
    points.add(
      Offset(endX, (primary + secondary) * waveHeight + verticalShift),
    );
    return points;
  }

  Path _createFillPath(Size size, List<Offset> points) {
    return Path()
      ..addPolygon(points, false)
      ..lineTo(size.width, 0)
      ..lineTo(0, 0)
      ..close();
  }

  /// Strokes only the open bottom wave contour so no dark border hugs the
  /// top, left, or right screen edges behind the system status bar.
  Path _createStrokePath(List<Offset> points) {
    return Path()..addPolygon(points, false);
  }

  @override
  bool shouldRepaint(covariant _BauhausLiquidPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue ||
        oldDelegate.primaryColor != primaryColor ||
        oldDelegate.secondaryColor != secondaryColor ||
        oldDelegate.strokeColor != strokeColor ||
        oldDelegate.yOffset != yOffset;
  }
}

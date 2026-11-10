import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class VerdictIllustration extends StatefulWidget {
  final String verdict;
  final double size;

  const VerdictIllustration({
    super.key,
    required this.verdict,
    this.size = 110,
  });

  @override
  State<VerdictIllustration> createState() => _VerdictIllustrationState();
}

class _VerdictIllustrationState extends State<VerdictIllustration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    _pulseAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final verdict = widget.verdict.toLowerCase();
    final isPhishing = verdict == 'phishing';
    final isSuspicious = verdict == 'suspicious';

    final Color primaryColor = isPhishing
        ? AppColors.danger
        : isSuspicious
            ? AppColors.warning
            : AppColors.safe;

    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        final scale = 1.0 + (_pulseAnimation.value * 0.05);
        final glowOpacity = 0.08 + (_pulseAnimation.value * 0.10);

        return Center(
          child: SizedBox(
            width: widget.size + 40,
            height: widget.size + 40,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Outer pulsating ambient glow ring
                Container(
                  width: widget.size + (26 * _pulseAnimation.value),
                  height: widget.size + (26 * _pulseAnimation.value),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: primaryColor.withValues(alpha: glowOpacity),
                  ),
                ),
                // Inner soft background circle
                Container(
                  width: widget.size,
                  height: widget.size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: primaryColor.withValues(alpha: 0.12),
                    border: Border.all(
                      color: primaryColor.withValues(alpha: 0.35),
                      width: 2,
                    ),
                  ),
                ),
                // Custom Vector Illustration
                Transform.scale(
                  scale: scale,
                  child: CustomPaint(
                    size: Size(widget.size * 0.75, widget.size * 0.75),
                    painter: _VerdictCustomPainter(
                      verdict: verdict,
                      color: primaryColor,
                      animationValue: _pulseAnimation.value,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _VerdictCustomPainter extends CustomPainter {
  final String verdict;
  final Color color;
  final double animationValue;

  _VerdictCustomPainter({
    required this.verdict,
    required this.color,
    required this.animationValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    if (verdict == 'phishing') {
      _paintPhishing(canvas, w, h);
    } else if (verdict == 'suspicious') {
      _paintSuspicious(canvas, w, h);
    } else {
      _paintSafe(canvas, w, h);
    }
  }

  void _paintPhishing(Canvas canvas, double w, double h) {
    // 1. Draw fishing line from top right down
    final linePaint = Paint()
      ..color = Colors.blueGrey.shade400
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    final linePath = Path()
      ..moveTo(w * 0.78, 0)
      ..quadraticBezierTo(
        w * 0.70 + (animationValue * 2),
        h * 0.25,
        w * 0.60,
        h * 0.40,
      );
    canvas.drawPath(linePath, linePaint);

    // 2. Draw metallic fishing hook (J curve with barb)
    final hookPaint = Paint()
      ..color = color
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final hookPath = Path()
      ..moveTo(w * 0.60, h * 0.40)
      ..lineTo(w * 0.60, h * 0.62)
      ..arcToPoint(
        Offset(w * 0.42, h * 0.64),
        radius: Radius.circular(w * 0.10),
        clockwise: true,
      )
      ..lineTo(w * 0.42, h * 0.52);
    canvas.drawPath(hookPath, hookPaint);

    // Draw hook barb
    final barbPaint = Paint()
      ..color = color
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(w * 0.42, h * 0.52),
      Offset(w * 0.48, h * 0.56),
      barbPaint,
    );

    // 3. Draw Bait/Letter envelope being hooked
    final envelopePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    final envelopeBorderPaint = Paint()
      ..color = color
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    final envRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(w * 0.38, h * 0.68),
        width: w * 0.36,
        height: h * 0.25,
      ),
      const Radius.circular(4),
    );
    canvas.drawRRect(envRect, envelopePaint);
    canvas.drawRRect(envRect, envelopeBorderPaint);

    // Envelope flap lines
    final flapPaint = Paint()
      ..color = color.withValues(alpha: 0.6)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final flapPath = Path()
      ..moveTo(w * 0.20, h * 0.56)
      ..lineTo(w * 0.38, h * 0.70)
      ..lineTo(w * 0.56, h * 0.56);
    canvas.drawPath(flapPath, flapPaint);

    // 4. Warning alert badge on the top left
    final alertBg = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(w * 0.22, h * 0.28), w * 0.14, alertBg);

    final alertExclaim = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(w * 0.22, h * 0.20),
      Offset(w * 0.22, h * 0.30),
      alertExclaim,
    );
    canvas.drawCircle(Offset(w * 0.22, h * 0.35), 1.8, Paint()..color = Colors.white);
  }

  void _paintSuspicious(Canvas canvas, double w, double h) {
    // Shield with warning mark
    final shieldPaint = Paint()
      ..color = color.withValues(alpha: 0.15)
      ..style = PaintingStyle.fill;
    final borderPaint = Paint()
      ..color = color
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke;

    final shieldPath = Path()
      ..moveTo(w * 0.50, h * 0.10)
      ..lineTo(w * 0.85, h * 0.25)
      ..cubicTo(w * 0.85, h * 0.65, w * 0.50, h * 0.90, w * 0.50, h * 0.90)
      ..cubicTo(w * 0.50, h * 0.90, w * 0.15, h * 0.65, w * 0.15, h * 0.25)
      ..close();

    canvas.drawPath(shieldPath, shieldPaint);
    canvas.drawPath(shieldPath, borderPaint);

    // Exclamation mark
    final exPaint = Paint()
      ..color = color
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(w * 0.50, h * 0.32), Offset(w * 0.50, h * 0.54), exPaint);
    canvas.drawCircle(Offset(w * 0.50, h * 0.66), 3.0, Paint()..color = color);
  }

  void _paintSafe(Canvas canvas, double w, double h) {
    // Shield with verified checkmark
    final shieldPaint = Paint()
      ..color = color.withValues(alpha: 0.15)
      ..style = PaintingStyle.fill;
    final borderPaint = Paint()
      ..color = color
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke;

    final shieldPath = Path()
      ..moveTo(w * 0.50, h * 0.10)
      ..lineTo(w * 0.85, h * 0.25)
      ..cubicTo(w * 0.85, h * 0.65, w * 0.50, h * 0.90, w * 0.50, h * 0.90)
      ..cubicTo(w * 0.50, h * 0.90, w * 0.15, h * 0.65, w * 0.15, h * 0.25)
      ..close();

    canvas.drawPath(shieldPath, shieldPaint);
    canvas.drawPath(shieldPath, borderPaint);

    // Bold Checkmark
    final checkPaint = Paint()
      ..color = color
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final checkPath = Path()
      ..moveTo(w * 0.35, h * 0.48)
      ..lineTo(w * 0.47, h * 0.60)
      ..lineTo(w * 0.66, h * 0.38);

    canvas.drawPath(checkPath, checkPaint);
  }

  @override
  bool shouldRepaint(covariant _VerdictCustomPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue ||
        oldDelegate.verdict != verdict ||
        oldDelegate.color != color;
  }
}


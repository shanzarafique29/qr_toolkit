import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

/// Corner brackets with an animated scan line. Turns green when [locked]
/// (a code was found).
class ScanFrame extends StatefulWidget {
  const ScanFrame({super.key, this.size = 250, this.locked = false});
  final double size;
  final bool locked;

  @override
  State<ScanFrame> createState() => _ScanFrameState();
}

class _ScanFrameState extends State<ScanFrame>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ac = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _ac.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final target = widget.locked ? AppColors.mint : AppColors.cyan;
    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: target),
      duration: const Duration(milliseconds: 250),
      builder: (_, c, __) {
        final color = c ?? target;
        return AnimatedScale(
          scale: widget.locked ? 1.04 : 1,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutBack,
          child: SizedBox(
            width: widget.size,
            height: widget.size,
            child: Stack(
              children: [
                if (widget.locked)
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.10),
                        borderRadius: BorderRadius.circular(22),
                      ),
                    ),
                  ),
                Positioned.fill(
                  child: CustomPaint(painter: _CornerPainter(color)),
                ),
                if (widget.locked)
                  Center(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.4, end: 1),
                      duration: const Duration(milliseconds: 320),
                      curve: Curves.easeOutBack,
                      builder: (_, v, child) =>
                          Transform.scale(scale: v, child: child),
                      child: Icon(Icons.check_circle_rounded,
                          size: 46, color: color),
                    ),
                  )
                else
                  Positioned.fill(
                    child: AnimatedBuilder(
                      animation: _ac,
                      builder: (_, __) {
                        final t = Curves.easeInOut.transform(_ac.value);
                        return Align(
                          alignment: Alignment(0, -0.9 + 1.8 * t),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Container(
                              height: 2,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(colors: [
                                  Colors.transparent,
                                  color,
                                  Colors.transparent,
                                ]),
                                boxShadow: [
                                  BoxShadow(
                                    color: color.withAlpha(150),
                                    blurRadius: 12,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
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

class _CornerPainter extends CustomPainter {
  _CornerPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    const r = 20.0; // corner radius
    const l = 36.0; // arm length
    final w = s.width, h = s.height;
    final path = Path()
      ..moveTo(0, l)
      ..lineTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..lineTo(l, 0)
      ..moveTo(w - l, 0)
      ..lineTo(w - r, 0)
      ..quadraticBezierTo(w, 0, w, r)
      ..lineTo(w, l)
      ..moveTo(w, h - l)
      ..lineTo(w, h - r)
      ..quadraticBezierTo(w, h, w - r, h)
      ..lineTo(w - l, h)
      ..moveTo(l, h)
      ..lineTo(r, h)
      ..quadraticBezierTo(0, h, 0, h - r)
      ..lineTo(0, h - l);

    // Soft glow under the crisp corners.
    canvas.drawPath(
      path,
      Paint()
        ..color = color.withOpacity(0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _CornerPainter old) => old.color != color;
}
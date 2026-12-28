import 'package:material_ui/material_ui.dart';

import '../theme/quantum_theme.dart';

/// Signature "SYSTEM OVERRIDE" laser sweep overlay triggered when a player
/// locks 3 Pure Sequences and unlocks the Tiplu.
class LaserOverrideOverlay extends StatefulWidget {
  const LaserOverrideOverlay({
    super.key,
    required this.actorName,
  });

  final String actorName;

  @override
  State<LaserOverrideOverlay> createState() => _LaserOverrideOverlayState();
}

class _LaserOverrideOverlayState extends State<LaserOverrideOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          final sweepX = -0.3 + t * 1.6;
          final opacity = t < 0.15
              ? t / 0.15
              : t > 0.78
                  ? (1.0 - t) / 0.22
                  : 1.0;

          return Opacity(
            opacity: opacity.clamp(0.0, 1.0),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Container(
                  color: const Color(0x55020C14),
                ),
                // Horizontal laser band sweep
                CustomPaint(
                  painter: _LaserSweepPainter(progress: sweepX),
                ),
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: const Color(0xD903151B),
                      border: Border.all(
                        color: QuantumColors.overrideGreen,
                        width: 1.6,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: QuantumColors.overrideGreen
                              .withValues(alpha: 0.45),
                          blurRadius: 30,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'SYSTEM OVERRIDE',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 5,
                            color: QuantumColors.overrideGreen,
                            shadows: [
                              Shadow(
                                color: QuantumColors.overrideGreen,
                                blurRadius: 18,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${widget.actorName} · 3 PURE SEQUENCES LOCKED',
                          style: const TextStyle(
                            fontSize: 11,
                            letterSpacing: 2.2,
                            fontWeight: FontWeight.w700,
                            color: QuantumColors.cyanBright,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _LaserSweepPainter extends CustomPainter {
  const _LaserSweepPainter({required this.progress});
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width * progress;
    final beam = Rect.fromLTWH(x - 90, 0, 180, size.height);
    canvas.drawRect(
      beam,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.transparent,
            QuantumColors.overrideGreen.withValues(alpha: 0.28),
            QuantumColors.cyanBright.withValues(alpha: 0.72),
            QuantumColors.overrideGreen.withValues(alpha: 0.28),
            Colors.transparent,
          ],
        ).createShader(beam),
    );

    // Dual horizon scanlines
    final linePaint = Paint()
      ..color = QuantumColors.overrideGreen.withValues(alpha: 0.6)
      ..strokeWidth = 1.4;
    canvas.drawLine(
      Offset(0, size.height * 0.34),
      Offset(size.width, size.height * 0.34),
      linePaint,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.66),
      Offset(size.width, size.height * 0.66),
      linePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _LaserSweepPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

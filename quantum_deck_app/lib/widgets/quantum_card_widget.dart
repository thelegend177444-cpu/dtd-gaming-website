import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/card_model.dart';
import '../theme/quantum_theme.dart';

/// Brushed titanium and dark glass 3D-styled Quantum Card with custom
/// geometric suit iconography, specular glare sheen, depth shadow,
/// and optional holographic Maal/Tiplu aura.
class QuantumCardWidget extends StatelessWidget {
  const QuantumCardWidget({
    super.key,
    required this.card,
    this.width = 62,
    this.height = 90,
    this.faceDown = false,
    this.selected = false,
    this.inPureMeld = false,
    this.maalRole = MaalRole.none,
    this.glitchPhase = 0.0,
    this.onTap,
  });

  final QuantumCard card;
  final double width;
  final double height;
  final bool faceDown;
  final bool selected;
  final bool inPureMeld;
  final MaalRole maalRole;
  final double glitchPhase;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final accent = card.isWildJoker ? QuantumColors.wild : card.suit.color;
    final hasMaal = maalRole != MaalRole.none;
    final rimColor = selected
        ? QuantumColors.cyanBright
        : hasMaal
            ? QuantumColors.overrideGreen
            : inPureMeld
                ? QuantumColors.cyanGlow
                : const Color(0x667D9AC2);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        width: width,
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(width * 0.14),
          boxShadow: [
            BoxShadow(
              color: const Color(0xB3000000),
              blurRadius: selected ? 18 : 10,
              offset: Offset(0, selected ? 10 : 5),
            ),
            if (selected || hasMaal || inPureMeld)
              BoxShadow(
                color: (hasMaal
                        ? QuantumColors.overrideGreen
                        : QuantumColors.cyanGlow)
                    .withValues(alpha: selected ? 0.55 : 0.30),
                blurRadius: selected ? 16 : 9,
                spreadRadius: selected ? 1.2 : 0.2,
              ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(width * 0.14),
          child: Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(
                painter: _CardSurfacePainter(
                  accent: accent,
                  rimColor: rimColor,
                  faceDown: faceDown,
                  selected: selected,
                  hasMaal: hasMaal,
                  isWild: card.isWildJoker,
                  glitchPhase: glitchPhase,
                ),
              ),
              if (!faceDown) _buildFaceContent(accent, hasMaal),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFaceContent(Color accent, bool hasMaal) {
    final rankSize = (width * 0.27).clamp(11.0, 26.0);
    final cornerGlyph = (width * 0.18).clamp(8.0, 17.0);
    final centerGlyph = (width * 0.42).clamp(16.0, 44.0);

    return Padding(
      padding: EdgeInsets.all(width * 0.08),
      child: Stack(
        children: [
          // Top-left rank & suit micro-glyph
          Align(
            alignment: Alignment.topLeft,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  card.rankLabel,
                  style: TextStyle(
                    fontSize: rankSize,
                    height: 0.95,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                    color: QuantumColors.textPrimary,
                    shadows: [
                      Shadow(
                        color: accent.withValues(alpha: 0.65),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                ),
                SizedBox(height: height * 0.015),
                CustomPaint(
                  size: Size.square(cornerGlyph),
                  painter: _QuantumSuitPainter(
                    suit: card.suit,
                    color: accent,
                    isWild: card.isWildJoker,
                  ),
                ),
              ],
            ),
          ),

          // Center geometric suit emblem with soft holographic glow
          Center(
            child: Transform.translate(
              offset: Offset(
                glitchPhase == 0 ? 0 : math.sin(glitchPhase * 40) * 1.5,
                height * 0.04,
              ),
              child: CustomPaint(
                size: Size.square(centerGlyph),
                painter: _QuantumSuitPainter(
                  suit: card.suit,
                  color: accent,
                  isWild: card.isWildJoker,
                  glow: true,
                ),
              ),
            ),
          ),

          // Bottom-right suit label chip (or inverted rank)
          Align(
            alignment: Alignment.bottomRight,
            child: Text(
              card.isWildJoker ? 'WILD' : card.rankLabel,
              style: TextStyle(
                fontSize: (width * 0.16).clamp(7.0, 14.0),
                fontWeight: FontWeight.w800,
                letterSpacing: card.isWildJoker ? 0.6 : 0,
                color: accent.withValues(alpha: 0.9),
              ),
            ),
          ),

          // Maal badge strip (TIPLU / POPLU / JHIPLU / ALTER / WILD)
          if (hasMaal)
            Positioned(
              right: 0,
              top: 0,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: width * 0.06,
                  vertical: 1.5,
                ),
                decoration: BoxDecoration(
                  color: QuantumColors.overrideGreen.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  maalRole.shortTag,
                  style: TextStyle(
                    fontSize: (width * 0.105).clamp(5.5, 9.5),
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.4,
                    color: const Color(0xFF021610),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CardSurfacePainter extends CustomPainter {
  const _CardSurfacePainter({
    required this.accent,
    required this.rimColor,
    required this.faceDown,
    required this.selected,
    required this.hasMaal,
    required this.isWild,
    required this.glitchPhase,
  });

  final Color accent;
  final Color rimColor;
  final bool faceDown;
  final bool selected;
  final bool hasMaal;
  final bool isWild;
  final double glitchPhase;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final radius = Radius.circular(size.width * 0.14);
    final rrect = RRect.fromRectAndRadius(rect, radius);

    // Base dark brushed obsidian/titanium slab
    final bgGrad = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: faceDown
          ? const [Color(0xFF15253D), Color(0xFF08101E), Color(0xFF112036)]
          : const [Color(0xFF1A283F), Color(0xFF0B1322), Color(0xFF121F33)],
    );
    canvas.drawRRect(rrect, Paint()..shader = bgGrad.createShader(rect));

    // Subtle horizontal brushed-metal lines
    final brushPaint = Paint()
      ..color = const Color(0x0CFFFFFF)
      ..strokeWidth = 0.6;
    for (double y = 3; y < size.height; y += 3.5) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), brushPaint);
    }

    if (faceDown) {
      _paintCardBack(canvas, size);
    } else {
      // Soft suit radial aura behind center emblem
      final aura = Paint()
        ..shader = RadialGradient(
          colors: [
            accent.withValues(alpha: hasMaal ? 0.34 : 0.20),
            Colors.transparent,
          ],
        ).createShader(
          Rect.fromCircle(
            center: Offset(size.width * 0.5, size.height * 0.54),
            radius: size.width * 0.58,
          ),
        );
      canvas.drawRRect(rrect, aura);

      // Inner chamfered glass bezel
      final innerRect = rect.deflate(size.width * 0.055);
      final innerRRect = RRect.fromRectAndRadius(
        innerRect,
        Radius.circular(size.width * 0.095),
      );
      canvas.drawRRect(
        innerRRect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = accent.withValues(alpha: hasMaal ? 0.55 : 0.26),
      );
    }

    // Diagonal specular glare streak across card glass
    final glarePath = Path()
      ..moveTo(-size.width * 0.2, size.height * 0.25)
      ..lineTo(size.width * 0.72, -size.height * 0.15)
      ..lineTo(size.width * 0.98, -size.height * 0.05)
      ..lineTo(size.width * 0.05, size.height * 0.55)
      ..close();
    canvas.drawPath(
      glarePath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: selected ? 0.22 : 0.13),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(rect),
    );

    // Optional holographic glitch scanline shift (used in Tiplu reveal)
    if (glitchPhase > 0) {
      final sliceY = (size.height * ((glitchPhase * 3.7) % 1.0));
      canvas.drawRect(
        Rect.fromLTWH(0, sliceY, size.width, 3.0),
        Paint()..color = QuantumColors.cyanGlow.withValues(alpha: 0.32),
      );
    }

    // Outer metallic rim stroke
    canvas.drawRRect(
      rrect.deflate(0.75),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = selected || hasMaal ? 1.8 : 1.05
        ..color = rimColor,
    );
  }

  void _paintCardBack(Canvas canvas, Size size) {
    final inset = size.width * 0.11;
    final frame = RRect.fromRectAndRadius(
      Offset(inset, inset) &
          Size(size.width - inset * 2, size.height - inset * 2),
      Radius.circular(size.width * 0.07),
    );
    canvas.drawRRect(
      frame,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = QuantumColors.cyanGlow.withValues(alpha: 0.48),
    );

    // Center diamond reactor core
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width * 0.22;
    final diamond = Path()
      ..moveTo(cx, cy - r * 1.35)
      ..lineTo(cx + r, cy)
      ..lineTo(cx, cy + r * 1.35)
      ..lineTo(cx - r, cy)
      ..close();
    canvas.drawPath(
      diamond,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = QuantumColors.cyanBright.withValues(alpha: 0.72),
    );
    canvas.drawCircle(
      Offset(cx, cy),
      size.width * 0.07,
      Paint()..color = QuantumColors.cyanGlow.withValues(alpha: 0.8),
    );
  }

  @override
  bool shouldRepaint(covariant _CardSurfacePainter oldDelegate) {
    return oldDelegate.selected != selected ||
        oldDelegate.faceDown != faceDown ||
        oldDelegate.hasMaal != hasMaal ||
        oldDelegate.glitchPhase != glitchPhase ||
        oldDelegate.accent != accent ||
        oldDelegate.rimColor != rimColor;
  }
}

/// Custom vector painter for the four futuristic suits:
/// Plasma (Heart), Solar (Diamond), Void (Spade), Cryo (Club), plus Wild Star.
class _QuantumSuitPainter extends CustomPainter {
  const _QuantumSuitPainter({
    required this.suit,
    required this.color,
    this.isWild = false,
    this.glow = false,
  });

  final QuantumSuit suit;
  final Color color;
  final bool isWild;
  final bool glow;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;

    final path = Path();
    if (isWild) {
      // Quantum 4-point star
      for (var i = 0; i < 8; i++) {
        final angle = i * math.pi / 4 - math.pi / 2;
        final rad = i.isEven ? w * 0.48 : w * 0.18;
        final x = cx + math.cos(angle) * rad;
        final y = cy + math.sin(angle) * rad;
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      path.close();
    } else {
      switch (suit) {
        case QuantumSuit.plasma:
          // Angular sci-fi heart
          path
            ..moveTo(cx, h * 0.88)
            ..lineTo(w * 0.10, h * 0.42)
            ..lineTo(w * 0.28, h * 0.15)
            ..lineTo(cx, h * 0.34)
            ..lineTo(w * 0.72, h * 0.15)
            ..lineTo(w * 0.90, h * 0.42)
            ..close();
          break;
        case QuantumSuit.solar:
          // Faceted quantum diamond
          path
            ..moveTo(cx, h * 0.08)
            ..lineTo(w * 0.88, cy)
            ..lineTo(cx, h * 0.92)
            ..lineTo(w * 0.12, cy)
            ..close();
          break;
        case QuantumSuit.voidSuit:
          // Stealth obsidian spade
          path
            ..moveTo(cx, h * 0.08)
            ..lineTo(w * 0.88, h * 0.56)
            ..lineTo(w * 0.68, h * 0.74)
            ..lineTo(cx + w * 0.06, h * 0.64)
            ..lineTo(cx + w * 0.14, h * 0.92)
            ..lineTo(cx - w * 0.14, h * 0.92)
            ..lineTo(cx - w * 0.06, h * 0.64)
            ..lineTo(w * 0.32, h * 0.74)
            ..lineTo(w * 0.12, h * 0.56)
            ..close();
          break;
        case QuantumSuit.cryo:
          // Crystalline trilobe club
          final r = w * 0.21;
          path
            ..addPolygon([
              Offset(cx, h * 0.08),
              Offset(cx + r, h * 0.30),
              Offset(cx, h * 0.50),
              Offset(cx - r, h * 0.30),
            ], true)
            ..addPolygon([
              Offset(w * 0.28, h * 0.36),
              Offset(cx, h * 0.56),
              Offset(w * 0.24, h * 0.72),
              Offset(w * 0.08, h * 0.54),
            ], true)
            ..addPolygon([
              Offset(w * 0.72, h * 0.36),
              Offset(w * 0.92, h * 0.54),
              Offset(w * 0.76, h * 0.72),
              Offset(cx, h * 0.56),
            ], true)
            ..addPolygon([
              Offset(cx - w * 0.08, h * 0.60),
              Offset(cx + w * 0.08, h * 0.60),
              Offset(cx + w * 0.16, h * 0.92),
              Offset(cx - w * 0.16, h * 0.92),
            ], true);
          break;
      }
    }

    if (glow) {
      canvas.drawPath(
        path,
        Paint()
          ..color = color.withValues(alpha: 0.38)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
    }
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = glow ? 1.0 : 0.6
        ..color = Colors.white.withValues(alpha: 0.45),
    );
  }

  @override
  bool shouldRepaint(covariant _QuantumSuitPainter oldDelegate) =>
      oldDelegate.suit != suit ||
      oldDelegate.color != color ||
      oldDelegate.isWild != isWild;
}

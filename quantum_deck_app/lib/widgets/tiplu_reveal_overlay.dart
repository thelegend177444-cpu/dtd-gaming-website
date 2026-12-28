import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/card_model.dart';
import '../theme/quantum_theme.dart';
import 'quantum_card_widget.dart';

/// Holographic Glitch/Tiplu reveal showcase presented after locking 3 pure sequences.
class TipluRevealOverlay extends StatefulWidget {
  const TipluRevealOverlay({
    super.key,
    required this.tipluCard,
    required this.onDismiss,
  });

  final QuantumCard tipluCard;
  final VoidCallback onDismiss;

  @override
  State<TipluRevealOverlay> createState() => _TipluRevealOverlayState();
}

class _TipluRevealOverlayState extends State<TipluRevealOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..forward();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.tipluCard;
    return Material(
      color: const Color(0xBB02060E),
      child: Center(
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (context, _) {
            final t = Curves.easeOutBack.transform(_ctrl.value.clamp(0.0, 1.0));
            final flipAngle = (1.0 - _ctrl.value.clamp(0.0, 1.0)) * math.pi;
            final glitch = _ctrl.value < 0.72 ? (1.0 - _ctrl.value) : 0.0;

            return Container(
              width: 390,
              padding: const EdgeInsets.all(20),
              decoration: QuantumTheme.glassPanel(
                radius: 20,
                borderColor: QuantumColors.overrideGreen,
                borderWidth: 1.4,
              ),
              child: Row(
                children: [
                  Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.0018)
                      ..scaleByDouble(t.clamp(0.4, 1.06), t.clamp(0.4, 1.06), 1.0, 1.0)
                      ..rotateY(flipAngle),
                    child: QuantumCardWidget(
                      card: c,
                      width: 96,
                      height: 138,
                      faceDown: flipAngle > math.pi / 2,
                      maalRole: MaalRole.tiplu,
                      glitchPhase: glitch,
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'HOLO-SCAN COMPLETE',
                          style: TextStyle(
                            fontSize: 9.5,
                            letterSpacing: 2.2,
                            fontWeight: FontWeight.w800,
                            color: QuantumColors.overrideGreen,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'TIPLU: ${c.rankLabel} ${c.suit.label}',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: QuantumColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '• TIPLU (${c.displayCode}) = +3 pts (Wild)\n'
                          '• POPLU / JHIPLU = +2 pts each\n'
                          '• ALTER (${c.suit.alterSuit.label} ${c.rankLabel}) = +5 pts\n'
                          '• MARRIAGE COMBO = +10 pts',
                          style: const TextStyle(
                            fontSize: 11.5,
                            height: 1.55,
                            color: QuantumColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: QuantumColors.overrideGreen,
                              foregroundColor: const Color(0xFF021610),
                            ),
                            onPressed: widget.onDismiss,
                            child: const Text(
                              'RESUME PROTOCOL',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.4,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

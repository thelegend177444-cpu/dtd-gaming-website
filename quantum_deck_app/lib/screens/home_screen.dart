import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../engine/game_controller.dart';
import '../models/card_model.dart';
import '../models/player_model.dart';
import '../theme/quantum_theme.dart';
import '../widgets/quantum_card_widget.dart';
import '../widgets/rules_modal.dart';

/// Ultra-futuristic dark obsidian command deck lobby screen (landscape).
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.controller});

  final QuantumGameController controller;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _floatCtrl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat(reverse: true);

  late int _playerCount = widget.controller.settings.playerCount;
  late BotDifficulty _difficulty = widget.controller.settings.difficulty;

  static const _showcaseCards = [
    QuantumCard(
      id: 'hero_1',
      deckIndex: 0,
      suit: QuantumSuit.cryo,
      rank: 1,
    ),
    QuantumCard(
      id: 'hero_2',
      deckIndex: 0,
      suit: QuantumSuit.solar,
      rank: 13,
    ),
    QuantumCard(
      id: 'hero_3',
      deckIndex: 0,
      suit: QuantumSuit.plasma,
      rank: 12,
    ),
    QuantumCard(
      id: 'hero_4',
      deckIndex: 0,
      suit: QuantumSuit.voidSuit,
      rank: 11,
    ),
  ];

  @override
  void dispose() {
    _floatCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Deep obsidian radial command deck background
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0.35, -0.25),
                radius: 1.25,
                colors: [
                  Color(0xFF0E2547),
                  Color(0xFF061022),
                  QuantumColors.obsidianBg,
                ],
              ),
            ),
          ),
          // Subtle horizon deck lines
          const CustomPaint(painter: _CommandDeckGridPainter()),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              child: Column(
                children: [
                  // Top mini bar
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(9),
                          gradient: const LinearGradient(
                            colors: [Color(0x445CE6FF), Color(0x223890FF)],
                          ),
                          border: Border.all(
                            color: QuantumColors.cyanGlow.withValues(alpha: 0.65),
                          ),
                        ),
                        child: const Text(
                          'DTD',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.8,
                            color: QuantumColors.cyanBright,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'DTD GAMING',
                            style: TextStyle(
                              fontSize: 12,
                              letterSpacing: 2.6,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            'MARRIAGE PROTOCOL · v1.0.0',
                            style: TextStyle(
                              fontSize: 8.5,
                              letterSpacing: 2.0,
                              color: QuantumColors.cyanGlow,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      _MiniToggle(
                        icon: c.settings.soundEnabled
                            ? Icons.volume_up_rounded
                            : Icons.volume_off_rounded,
                        label: 'AUDIO',
                        active: c.settings.soundEnabled,
                        onTap: c.toggleSound,
                      ),
                      const SizedBox(width: 8),
                      _MiniToggle(
                        icon: c.settings.hapticsEnabled
                            ? Icons.vibration_rounded
                            : Icons.smartphone_rounded,
                        label: 'HAPTIC',
                        active: c.settings.hapticsEnabled,
                        onTap: c.toggleHaptics,
                      ),
                      const SizedBox(width: 8),
                      _MiniToggle(
                        icon: Icons.menu_book_rounded,
                        label: 'RULES',
                        active: true,
                        onTap: () => RulesModal.show(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Main split hero
                  Expanded(
                    child: Row(
                      children: [
                        // Left control column
                        Expanded(
                          flex: 6,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'CLASSIC NEPALI 21-CARD MARRIAGE',
                                style: TextStyle(
                                  fontSize: 10,
                                  letterSpacing: 3.0,
                                  fontWeight: FontWeight.w800,
                                  color: QuantumColors.cyanGlow,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'QUANTUM DECK',
                                style: TextStyle(
                                  fontSize: 40,
                                  height: 0.96,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.8,
                                  color: QuantumColors.textPrimary,
                                  shadows: [
                                    Shadow(
                                      color: Color(0x665CE6FF),
                                      blurRadius: 24,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'MARRIAGE PROTOCOL',
                                style: TextStyle(
                                  fontSize: 14,
                                  letterSpacing: 5.5,
                                  fontWeight: FontWeight.w700,
                                  color: QuantumColors.cyanBright,
                                ),
                              ),
                              const SizedBox(height: 16),
                              // Player count & AI tier selector glass bar
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                decoration: QuantumTheme.glassPanel(radius: 14),
                                child: Wrap(
                                  spacing: 16,
                                  runSpacing: 8,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Text(
                                          'PLAYERS',
                                          style: TextStyle(
                                            fontSize: 9.5,
                                            letterSpacing: 1.5,
                                            fontWeight: FontWeight.w800,
                                            color: QuantumColors.textMuted,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        for (final n in [2, 3, 4, 5])
                                          Padding(
                                            padding: const EdgeInsets.only(right: 4),
                                            child: _SelectChip(
                                              text: '$n',
                                              selected: _playerCount == n,
                                              onTap: () => setState(
                                                () => _playerCount = n,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Text(
                                          'AI CORE',
                                          style: TextStyle(
                                            fontSize: 9.5,
                                            letterSpacing: 1.5,
                                            fontWeight: FontWeight.w800,
                                            color: QuantumColors.textMuted,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        for (final d in BotDifficulty.values)
                                          Padding(
                                            padding: const EdgeInsets.only(right: 4),
                                            child: _SelectChip(
                                              text: d.label.split(' ').first,
                                              selected: _difficulty == d,
                                              onTap: () => setState(
                                                () => _difficulty = d,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: QuantumColors.cyanGlow,
                                      foregroundColor: const Color(0xFF03101D),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 26,
                                        vertical: 14,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    onPressed: () => c.startNewMatch(
                                      playerCount: _playerCount,
                                      difficulty: _difficulty,
                                    ),
                                    icon: const Icon(Icons.play_arrow_rounded),
                                    label: const Text(
                                      'LAUNCH MATCH',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 1.8,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  const Text(
                                    'OFFLINE · 3 DECKS · 60 FPS',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      letterSpacing: 1.8,
                                      color: QuantumColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        // Right floating 3D card fan showcase
                        Expanded(
                          flex: 5,
                          child: AnimatedBuilder(
                            animation: _floatCtrl,
                            builder: (context, _) {
                              final t = _floatCtrl.value;
                              return Center(
                                child: SizedBox(
                                  width: 300,
                                  height: 190,
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      for (var i = 0; i < _showcaseCards.length; i++)
                                        Transform.translate(
                                          offset: Offset(
                                            (i - 1.5) * 48,
                                            math.sin(t * math.pi * 2 + i * 0.9) * 7 +
                                                (i == 1 || i == 2 ? -6 : 6),
                                          ),
                                          child: Transform(
                                            alignment: Alignment.bottomCenter,
                                            transform: Matrix4.identity()
                                              ..setEntry(3, 2, 0.0014)
                                              ..rotateZ((i - 1.5) * 0.14)
                                              ..rotateY((i - 1.5) * -0.10),
                                            child: QuantumCardWidget(
                                              card: _showcaseCards[i],
                                              width: 84,
                                              height: 124,
                                              selected: i == 0,
                                              maalRole: i == 2
                                                  ? MaalRole.tiplu
                                                  : MaalRole.none,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SelectChip extends StatelessWidget {
  const _SelectChip({
    required this.text,
    required this.selected,
    required this.onTap,
  });

  final String text;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(7),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(7),
          color: selected
              ? QuantumColors.cyanGlow
              : const Color(0x55061529),
          border: Border.all(
            color: selected
                ? QuantumColors.cyanBright
                : QuantumColors.panelBorder,
          ),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.8,
            color: selected
                ? const Color(0xFF02101D)
                : QuantumColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _MiniToggle extends StatelessWidget {
  const _MiniToggle({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: QuantumTheme.glassPanel(
          radius: 9,
          borderColor: active
              ? QuantumColors.cyanGlow.withValues(alpha: 0.45)
              : const Color(0x286D8EAE),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: active ? QuantumColors.cyanBright : QuantumColors.textMuted,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 9.5,
                letterSpacing: 1.0,
                fontWeight: FontWeight.w800,
                color: active
                    ? QuantumColors.textPrimary
                    : QuantumColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CommandDeckGridPainter extends CustomPainter {
  const _CommandDeckGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = QuantumColors.cyanGlow.withValues(alpha: 0.08);
    final center = Offset(size.width * 0.72, size.height * 0.48);
    canvas.drawCircle(center, size.height * 0.48, arcPaint);
    canvas.drawCircle(center, size.height * 0.66, arcPaint);
    canvas.drawLine(
      Offset(0, size.height * 0.84),
      Offset(size.width, size.height * 0.84),
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

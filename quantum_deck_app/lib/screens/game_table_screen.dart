import 'package:material_ui/material_ui.dart';

import '../engine/game_controller.dart';
import '../models/card_model.dart';
import '../models/player_model.dart';
import '../theme/quantum_theme.dart';
import '../widgets/command_deck_hud.dart';
import '../widgets/fan_hand_widget.dart';
import '../widgets/laser_override_overlay.dart';
import '../widgets/quantum_card_widget.dart';
import '../widgets/rules_modal.dart';
import '../widgets/show_tally_modal.dart';
import '../widgets/tiplu_reveal_overlay.dart';

/// Landscape command deck game table featuring opponent pods, magnetic
/// draw/discard deck tray, locked Tiplu pedestal, 21-card fan hand,
/// SYSTEM OVERRIDE laser sweep, and animated SHOW tally.
class GameTableScreen extends StatelessWidget {
  const GameTableScreen({super.key, required this.controller});

  final QuantumGameController controller;

  @override
  Widget build(BuildContext context) {
    final human = controller.humanPlayer;
    if (human == null) return const SizedBox.shrink();

    final opponents = controller.players.skip(1).toList();
    final eval = human.lastEvaluation;
    final canDraw = controller.isHumanTurn &&
        controller.turnStage == TurnStage.draw;
    final canDiscard = controller.isHumanTurn &&
        controller.turnStage == TurnStage.discard &&
        controller.selectedCardId != null;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Dark obsidian sci-fi table surface
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -0.1),
                radius: 1.15,
                colors: [
                  Color(0xFF0E2444),
                  Color(0xFF071326),
                  QuantumColors.obsidianBg,
                ],
              ),
            ),
          ),
          const CustomPaint(painter: _TableDeckArcPainter()),

          // Main landscape table layout
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Column(
                children: [
                  // Minimal glass HUD strip
                  CommandDeckHud(
                    roundNumber: controller.roundNumber,
                    deckCount: controller.drawPile.length,
                    remainingSeconds: controller.remainingSeconds,
                    maxSeconds: controller.settings.turnSeconds,
                    liveScore: human.totalScore,
                    maalPoints: human.lastMaal.total,
                    pureSequences: eval?.pureSequences ?? 0,
                    hasSeenTiplu: human.hasSeenTiplu,
                    tipluCard: controller.tipluCard,
                    soundEnabled: controller.settings.soundEnabled,
                    hapticsEnabled: controller.settings.hapticsEnabled,
                    onToggleSound: controller.toggleSound,
                    onToggleHaptics: controller.toggleHaptics,
                    onOpenRules: () => RulesModal.show(context),
                    onLeave: controller.returnToLobby,
                  ),

                  const SizedBox(height: 6),

                  // Opponent pods strip
                  SizedBox(
                    height: 46,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < opponents.length; i++)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: _OpponentPod(
                              player: opponents[i],
                              isActive: controller.currentPlayerIndex == i + 1,
                            ),
                          ),
                      ],
                    ),
                  ),

                  // Center deck / discard / Tiplu reactor tray
                  Expanded(
                    flex: 5,
                    child: Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Locked or revealed Tiplu pedestal
                          _TraySlot(
                            label: human.hasSeenTiplu ? 'TIPLU' : 'LOCKED',
                            accent: human.hasSeenTiplu
                                ? QuantumColors.overrideGreen
                                : QuantumColors.textMuted,
                            child: controller.tipluCard == null
                                ? const SizedBox(width: 58, height: 84)
                                : QuantumCardWidget(
                                    card: controller.tipluCard!,
                                    width: 58,
                                    height: 84,
                                    faceDown: !human.hasSeenTiplu,
                                    maalRole: human.hasSeenTiplu
                                        ? MaalRole.tiplu
                                        : MaalRole.none,
                                  ),
                          ),

                          const SizedBox(width: 24),

                          // Draw Pile (tap to draw)
                          _TraySlot(
                            label: 'DECK (${controller.drawPile.length})',
                            accent: canDraw
                                ? QuantumColors.cyanBright
                                : QuantumColors.cyanGlow,
                            glow: canDraw,
                            onTap: canDraw ? controller.drawFromDeck : null,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                if (controller.drawPile.length > 2)
                                  const Positioned(
                                    left: 4,
                                    top: 3,
                                    child: _DeckShadowSlab(),
                                  ),
                                const Positioned(
                                  left: 2,
                                  top: 1.5,
                                  child: _DeckShadowSlab(),
                                ),
                                QuantumCardWidget(
                                  card: controller.tipluCard ??
                                      const QuantumCard(
                                        id: 'back',
                                        deckIndex: 0,
                                        suit: QuantumSuit.cryo,
                                        rank: 1,
                                      ),
                                  width: 60,
                                  height: 86,
                                  faceDown: true,
                                  selected: canDraw,
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(width: 18),

                          // Center turn status & discard button
                          SizedBox(
                            width: 168,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  controller.statusBanner,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  style: TextStyle(
                                    fontSize: 10,
                                    letterSpacing: 1.2,
                                    fontWeight: FontWeight.w900,
                                    color: controller.isHumanTurn
                                        ? QuantumColors.cyanBright
                                        : QuantumColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                if (canDiscard)
                                  FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: QuantumColors.plasma,
                                      foregroundColor: Colors.white,
                                      visualDensity: VisualDensity.compact,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 8,
                                      ),
                                    ),
                                    onPressed: () => controller.discardCard(
                                      controller.selectedCardId!,
                                    ),
                                    icon: const Icon(
                                      Icons.upload_rounded,
                                      size: 15,
                                    ),
                                    label: const Text(
                                      'DISCARD',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 1.2,
                                      ),
                                    ),
                                  )
                                else if (canDraw)
                                  const Text(
                                    'TAP DECK OR OPEN CARD',
                                    style: TextStyle(
                                      fontSize: 8.5,
                                      letterSpacing: 1.2,
                                      color: QuantumColors.textMuted,
                                    ),
                                  ),
                              ],
                            ),
                          ),

                          const SizedBox(width: 18),

                          // Open Discard Pile (tap to draw top discard)
                          _TraySlot(
                            label: 'DISCARD',
                            accent: canDraw
                                ? QuantumColors.amberAlert
                                : QuantumColors.panelBorder,
                            glow: canDraw,
                            onTap: canDraw ? controller.drawFromDiscard : null,
                            child: controller.topDiscard != null
                                ? AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 220),
                                    transitionBuilder: (child, anim) =>
                                        ScaleTransition(
                                      scale: CurvedAnimation(
                                        parent: anim,
                                        curve: Curves.easeOutBack,
                                      ),
                                      child: FadeTransition(
                                        opacity: anim,
                                        child: child,
                                      ),
                                    ),
                                    child: QuantumCardWidget(
                                      key: ValueKey(controller.topDiscard!.id),
                                      card: controller.topDiscard!,
                                      width: 60,
                                      height: 86,
                                      selected: canDraw,
                                    ),
                                  )
                                : const SizedBox(width: 60, height: 86),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Auto-sort & Lock Override / SHOW controls
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: SortControlBar(
                      onSort: controller.autoSortHuman,
                      canLockOverride: eval?.canLockOverride ?? false,
                      hasSeenTiplu: human.hasSeenTiplu,
                      canShow: eval?.canDeclareShow ?? false,
                      onLockOverride: controller.lockOverrideAndRevealTiplu,
                      onShow: controller.declareHumanShow,
                    ),
                  ),

                  // Human player 21-card fanned hand
                  Expanded(
                    flex: 6,
                    child: FanHandWidget(
                      cards: human.hand,
                      selectedCardId: controller.selectedCardId,
                      tiplu: controller.tipluCard,
                      hasSeenTiplu: human.hasSeenTiplu,
                      evaluation: eval,
                      groupSplits: controller.groupSplits,
                      onSelectCard: controller.selectCard,
                      onReorderCard: controller.reorderHandCard,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Magnetic card flight feedback pulse (top-center subtle chip)
          if (controller.lastFlight != null)
            Positioned(
              key: ValueKey('flight_${controller.lastFlight!.seq}'),
              right: 18,
              top: 64,
              child: IgnorePointer(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 1.0, end: 0.0),
                  duration: const Duration(milliseconds: 850),
                  builder: (context, value, child) => Opacity(
                    opacity: value,
                    child: Transform.translate(
                      offset: Offset(0, -14 * (1 - value)),
                      child: child,
                    ),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: const Color(0xBB07162E),
                      border: Border.all(
                        color: QuantumColors.cyanGlow.withValues(alpha: 0.55),
                      ),
                    ),
                    child: Text(
                      controller.lastFlight!.isDraw
                          ? 'DRAW ← ${controller.lastFlight!.fromDiscard ? "DISCARD" : "DECK"}'
                          : 'DISCARD → ${controller.lastFlight!.card.displayCode}',
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.0,
                        color: QuantumColors.cyanBright,
                      ),
                    ),
                  ),
                ),
              ),
            ),

          // SYSTEM OVERRIDE laser sweep overlay
          if (controller.showOverrideLaser)
            LaserOverrideOverlay(
              actorName: controller.overrideActorName ?? 'PLAYER',
            ),

          // Holographic Glitch Tiplu Reveal modal
          if (controller.showTipluReveal && controller.tipluCard != null)
            TipluRevealOverlay(
              tipluCard: controller.tipluCard!,
              onDismiss: controller.dismissTipluReveal,
            ),

          // Top-down animated SHOW score tally modal
          if (controller.phase == GamePhase.showTally)
            ShowTallyModal(
              roundNumber: controller.roundNumber,
              tipluCard: controller.tipluCard,
              entries: controller.lastSettlement,
              onNextRound: controller.nextRound,
              onLobby: controller.returnToLobby,
            ),
        ],
      ),
    );
  }
}

class _OpponentPod extends StatelessWidget {
  const _OpponentPod({required this.player, required this.isActive});

  final PlayerState player;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: QuantumTheme.glassPanel(
        radius: 10,
        borderColor: isActive
            ? QuantumColors.cyanGlow
            : player.hasSeenTiplu
                ? QuantumColors.overrideGreen.withValues(alpha: 0.55)
                : QuantumColors.panelBorder,
        borderWidth: isActive ? 1.5 : 1.0,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isActive
                  ? QuantumColors.cyanGlow
                  : player.hasSeenTiplu
                      ? QuantumColors.overrideGreen
                      : QuantumColors.textMuted,
              boxShadow: isActive
                  ? const [
                      BoxShadow(color: QuantumColors.cyanGlow, blurRadius: 8),
                    ]
                  : null,
            ),
          ),
          const SizedBox(width: 7),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                player.name,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.0,
                ),
              ),
              Text(
                '${player.hand.length}c · ${player.hasSeenTiplu ? "SEEN" : "LOCKED"} · ${player.totalScore >= 0 ? "+" : ""}${player.totalScore}',
                style: TextStyle(
                  fontSize: 8.5,
                  fontWeight: FontWeight.w700,
                  color: player.hasSeenTiplu
                      ? QuantumColors.overrideGreen
                      : QuantumColors.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TraySlot extends StatelessWidget {
  const _TraySlot({
    required this.label,
    required this.accent,
    required this.child,
    this.glow = false,
    this.onTap,
  });

  final String label;
  final Color accent;
  final Widget child;
  final bool glow;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              border: Border.all(
                color: glow ? accent : accent.withValues(alpha: 0.28),
                width: glow ? 1.6 : 1.0,
              ),
              boxShadow: glow
                  ? [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.35),
                        blurRadius: 16,
                      ),
                    ]
                  : null,
            ),
            child: child,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 8.5,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }
}

class _DeckShadowSlab extends StatelessWidget {
  const _DeckShadowSlab();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 60,
      height: 86,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(9),
        color: const Color(0xFF0B1628),
        border: Border.all(color: const Color(0x3368DCFF)),
      ),
    );
  }
}

class _TableDeckArcPainter extends CustomPainter {
  const _TableDeckArcPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = QuantumColors.cyanGlow.withValues(alpha: 0.08);
    final oval = Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.44),
      width: size.width * 0.78,
      height: size.height * 0.54,
    );
    canvas.drawOval(oval, p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

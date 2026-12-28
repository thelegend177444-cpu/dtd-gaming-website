import 'package:material_ui/material_ui.dart';

import '../models/card_model.dart';
import '../models/player_model.dart';
import '../theme/quantum_theme.dart';
import 'quantum_card_widget.dart';

/// Minimal frosted glass top HUD for the landscape command deck table.
class CommandDeckHud extends StatelessWidget {
  const CommandDeckHud({
    super.key,
    required this.roundNumber,
    required this.deckCount,
    required this.remainingSeconds,
    required this.maxSeconds,
    required this.liveScore,
    required this.maalPoints,
    required this.pureSequences,
    required this.hasSeenTiplu,
    required this.tipluCard,
    required this.soundEnabled,
    required this.hapticsEnabled,
    required this.onToggleSound,
    required this.onToggleHaptics,
    required this.onOpenRules,
    required this.onLeave,
  });

  final int roundNumber;
  final int deckCount;
  final int remainingSeconds;
  final int maxSeconds;
  final int liveScore;
  final int maalPoints;
  final int pureSequences;
  final bool hasSeenTiplu;
  final QuantumCard? tipluCard;
  final bool soundEnabled;
  final bool hapticsEnabled;
  final VoidCallback onToggleSound;
  final VoidCallback onToggleHaptics;
  final VoidCallback onOpenRules;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final timerRatio =
        maxSeconds <= 0 ? 0.0 : (remainingSeconds / maxSeconds).clamp(0.0, 1.0);
    final timerColor = remainingSeconds <= 7
        ? QuantumColors.danger
        : QuantumColors.cyanGlow;

    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: QuantumTheme.glassPanel(radius: 12),
      child: Row(
        children: [
          // Back / Lobby button
          _HudIconBtn(
            icon: Icons.chevron_left_rounded,
            tooltip: 'Command Lobby',
            onTap: onLeave,
          ),
          const SizedBox(width: 6),
          // Round + Deck counter
          _HudPill(
            label: 'R$roundNumber',
            value: 'DECK $deckCount',
            accent: QuantumColors.cyanGlow,
          ),
          const SizedBox(width: 6),
          // Turn Timer Ring
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: const Color(0x66061326),
              border: Border.all(color: timerColor.withValues(alpha: 0.45)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    value: timerRatio,
                    strokeWidth: 2.3,
                    backgroundColor: const Color(0x336D8EAE),
                    valueColor: AlwaysStoppedAnimation(timerColor),
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  '${remainingSeconds}s',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: timerColor,
                  ),
                ),
              ],
            ),
          ),

          const Spacer(),

          // Pure Sequences progress indicator
          _HudPill(
            label: 'PURE',
            value: '$pureSequences/3',
            accent: pureSequences >= 3
                ? QuantumColors.overrideGreen
                : QuantumColors.amberAlert,
          ),
          const SizedBox(width: 6),

          // Maal / Tiplu Indicator
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: const Color(0x66061326),
              border: Border.all(
                color: hasSeenTiplu
                    ? QuantumColors.overrideGreen.withValues(alpha: 0.6)
                    : QuantumColors.panelBorder,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (hasSeenTiplu && tipluCard != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: QuantumCardWidget(
                      card: tipluCard!,
                      width: 22,
                      height: 30,
                    ),
                  ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasSeenTiplu ? 'TIPLU OPEN' : 'MAAL LOCKED',
                      style: TextStyle(
                        fontSize: 8.5,
                        letterSpacing: 0.9,
                        fontWeight: FontWeight.w800,
                        color: hasSeenTiplu
                            ? QuantumColors.overrideGreen
                            : QuantumColors.textMuted,
                      ),
                    ),
                    Text(
                      hasSeenTiplu ? '$maalPoints PTS' : '3 PURE TO SEE',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: QuantumColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),

          // Live score pill
          _HudPill(
            label: 'SCORE',
            value: liveScore >= 0 ? '+$liveScore' : '$liveScore',
            accent: liveScore >= 0
                ? QuantumColors.cyanBright
                : QuantumColors.danger,
          ),

          const Spacer(),

          // Sound, Haptics, Rules toggles
          _HudIconBtn(
            icon: soundEnabled ? Icons.volume_up_rounded : Icons.volume_off_rounded,
            active: soundEnabled,
            tooltip: 'Sound',
            onTap: onToggleSound,
          ),
          const SizedBox(width: 4),
          _HudIconBtn(
            icon: hapticsEnabled ? Icons.vibration_rounded : Icons.smartphone_rounded,
            active: hapticsEnabled,
            tooltip: 'Haptics',
            onTap: onToggleHaptics,
          ),
          const SizedBox(width: 4),
          _HudIconBtn(
            icon: Icons.menu_book_rounded,
            active: true,
            tooltip: 'Rules & Maal Guide',
            onTap: onOpenRules,
          ),
        ],
      ),
    );
  }
}

/// Compact auto-sort chip strip placed right above the hand fan.
class SortControlBar extends StatelessWidget {
  const SortControlBar({
    super.key,
    required this.onSort,
    required this.canLockOverride,
    required this.hasSeenTiplu,
    required this.canShow,
    required this.onLockOverride,
    required this.onShow,
  });

  final ValueChanged<SortMode> onSort;
  final bool canLockOverride;
  final bool hasSeenTiplu;
  final bool canShow;
  final VoidCallback onLockOverride;
  final VoidCallback onShow;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _ActionChip(
          label: 'SUIT',
          icon: Icons.category_outlined,
          onTap: () => onSort(SortMode.suit),
        ),
        const SizedBox(width: 6),
        _ActionChip(
          label: 'SEQUENCE',
          icon: Icons.linear_scale_rounded,
          onTap: () => onSort(SortMode.sequence),
        ),
        const SizedBox(width: 6),
        _ActionChip(
          label: 'VALUE',
          icon: Icons.sort_rounded,
          onTap: () => onSort(SortMode.value),
        ),
        if (canLockOverride && !hasSeenTiplu) ...[
          const SizedBox(width: 12),
          _ActionChip(
            label: 'LOCK OVERRIDE',
            icon: Icons.bolt_rounded,
            accent: QuantumColors.overrideGreen,
            highlight: true,
            onTap: onLockOverride,
          ),
        ],
        if (canShow) ...[
          const SizedBox(width: 12),
          _ActionChip(
            label: 'DECLARE SHOW',
            icon: Icons.workspace_premium_rounded,
            accent: QuantumColors.amberAlert,
            highlight: true,
            onTap: onShow,
          ),
        ],
      ],
    );
  }
}

class _HudPill extends StatelessWidget {
  const _HudPill({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: const Color(0x66061326),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 8,
              letterSpacing: 1.0,
              fontWeight: FontWeight.w700,
              color: QuantumColors.textMuted,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w900,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }
}

class _HudIconBtn extends StatelessWidget {
  const _HudIconBtn({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.active = true,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: onTap,
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            color: const Color(0x66061326),
            border: Border.all(
              color: active
                  ? QuantumColors.cyanGlow.withValues(alpha: 0.38)
                  : const Color(0x286D8EAE),
            ),
          ),
          child: Icon(
            icon,
            size: 16,
            color: active ? QuantumColors.cyanBright : QuantumColors.textMuted,
          ),
        ),
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({
    required this.label,
    required this.icon,
    required this.onTap,
    this.accent = QuantumColors.cyanGlow,
    this.highlight = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final Color accent;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          color: highlight
              ? accent.withValues(alpha: 0.22)
              : const Color(0x9907172E),
          border: Border.all(
            color: accent.withValues(alpha: highlight ? 0.9 : 0.38),
            width: highlight ? 1.3 : 1.0,
          ),
          boxShadow: highlight
              ? [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.35),
                    blurRadius: 12,
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: accent),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 9.5,
                letterSpacing: 1.0,
                fontWeight: FontWeight.w900,
                color: highlight ? QuantumColors.textPrimary : accent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

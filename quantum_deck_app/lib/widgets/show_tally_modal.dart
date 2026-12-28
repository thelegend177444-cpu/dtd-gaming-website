import 'package:material_ui/material_ui.dart';

import '../models/card_model.dart';
import '../models/player_model.dart';
import '../theme/quantum_theme.dart';
import 'quantum_card_widget.dart';

/// Top-down animated SHOW score tally modal with Maal breakdown and zero-sum payouts.
class ShowTallyModal extends StatefulWidget {
  const ShowTallyModal({
    super.key,
    required this.roundNumber,
    required this.tipluCard,
    required this.entries,
    required this.onNextRound,
    required this.onLobby,
  });

  final int roundNumber;
  final QuantumCard? tipluCard;
  final List<RoundScoreEntry> entries;
  final VoidCallback onNextRound;
  final VoidCallback onLobby;

  @override
  State<ShowTallyModal> createState() => _ShowTallyModalState();
}

class _ShowTallyModalState extends State<ShowTallyModal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
  )..forward();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final winner = widget.entries.where((e) => e.isWinner).firstOrNull;
    return Material(
      color: const Color(0xCC02060F),
      child: Center(
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, -0.35),
            end: Offset.zero,
          ).animate(
            CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic),
          ),
          child: FadeTransition(
            opacity: _ctrl,
            child: Container(
              width: 680,
              constraints: const BoxConstraints(maxHeight: 330),
              padding: const EdgeInsets.all(18),
              decoration: QuantumTheme.glassPanel(
                radius: 20,
                borderColor: QuantumColors.amberAlert.withValues(alpha: 0.7),
                borderWidth: 1.4,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      if (widget.tipluCard != null) ...[
                        QuantumCardWidget(
                          card: widget.tipluCard!,
                          width: 34,
                          height: 48,
                          maalRole: MaalRole.tiplu,
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ROUND ${widget.roundNumber} · SHOW TALLY',
                              style: const TextStyle(
                                fontSize: 10,
                                letterSpacing: 2.6,
                                fontWeight: FontWeight.w800,
                                color: QuantumColors.amberAlert,
                              ),
                            ),
                            Text(
                              winner != null
                                  ? '${winner.name} DECLARED SHOW'
                                  : 'ROUND SETTLEMENT',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                color: QuantumColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: QuantumColors.textSecondary,
                          side: const BorderSide(color: QuantumColors.panelBorder),
                        ),
                        onPressed: widget.onLobby,
                        child: const Text('LOBBY'),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: QuantumColors.cyanGlow,
                          foregroundColor: const Color(0xFF03101D),
                        ),
                        onPressed: widget.onNextRound,
                        child: const Text(
                          'NEXT ROUND',
                          style: TextStyle(fontWeight: FontWeight.w900),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Table Header
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    child: Row(
                      children: [
                        Expanded(flex: 3, child: _HeadCell('PLAYER')),
                        Expanded(flex: 2, child: _HeadCell('STATUS')),
                        Expanded(flex: 2, child: _HeadCell('MAAL')),
                        Expanded(flex: 2, child: _HeadCell('GAME Δ')),
                        Expanded(flex: 2, child: _HeadCell('ROUND Δ')),
                        Expanded(flex: 2, child: _HeadCell('TOTAL')),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: QuantumColors.panelBorder),
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.only(top: 6),
                      itemCount: widget.entries.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 4),
                      itemBuilder: (context, index) {
                        final e = widget.entries[index];
                        final delay = (index * 0.12).clamp(0.0, 0.5);
                        final rowAnim = CurvedAnimation(
                          parent: _ctrl,
                          curve: Interval(delay, (delay + 0.45).clamp(0.0, 1.0),
                              curve: Curves.easeOutCubic),
                        );
                        return FadeTransition(
                          opacity: rowAnim,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              color: e.isWinner
                                  ? QuantumColors.amberAlert.withValues(alpha: 0.14)
                                  : const Color(0x5508162C),
                              border: Border.all(
                                color: e.isWinner
                                    ? QuantumColors.amberAlert.withValues(alpha: 0.6)
                                    : const Color(0x2868DCFF),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: Text(
                                    '${e.name} (${e.callsign})',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: e.isWinner
                                          ? QuantumColors.amberAlert
                                          : QuantumColors.textPrimary,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    e.isWinner
                                        ? 'SHOW'
                                        : e.hasSeenTiplu
                                            ? 'SEEN'
                                            : 'UNSEEN',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: e.isWinner
                                          ? QuantumColors.overrideGreen
                                          : e.hasSeenTiplu
                                              ? QuantumColors.cyanGlow
                                              : QuantumColors.danger,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    '${e.maal.total} pts${e.maal.hasMarriage ? " ★" : ""}',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: QuantumColors.textPrimary,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: _SignedCell(e.gameDelta),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: _SignedCell(e.roundDelta, bold: true),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: _SignedCell(e.newTotal, bold: true),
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
          ),
        ),
      ),
    );
  }
}

class _HeadCell extends StatelessWidget {
  const _HeadCell(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 9,
        letterSpacing: 1.4,
        fontWeight: FontWeight.w800,
        color: QuantumColors.textMuted,
      ),
    );
  }
}

class _SignedCell extends StatelessWidget {
  const _SignedCell(this.value, {this.bold = false});
  final int value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final text = value > 0 ? '+$value' : '$value';
    final color = value > 0
        ? QuantumColors.overrideGreen
        : value < 0
            ? QuantumColors.danger
            : QuantumColors.textSecondary;
    return Text(
      text,
      style: TextStyle(
        fontSize: 12,
        fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
        color: color,
      ),
    );
  }
}

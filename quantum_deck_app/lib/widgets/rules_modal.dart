import 'package:material_ui/material_ui.dart';

import '../models/card_model.dart';
import '../theme/quantum_theme.dart';

/// Compact landscape Rules & Maal reference dialog for Classic Nepali 21-Card Marriage.
class RulesModal extends StatelessWidget {
  const RulesModal({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (_) => const RulesModal(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680, maxHeight: 330),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: DefaultTabController(
            length: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.auto_awesome_rounded,
                      color: QuantumColors.cyanGlow,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'MARRIAGE PROTOCOL · RULES',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.8,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const TabBar(
                  indicatorColor: QuantumColors.cyanGlow,
                  labelColor: QuantumColors.cyanGlow,
                  unselectedLabelColor: QuantumColors.textMuted,
                  labelStyle: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.4,
                  ),
                  tabs: [
                    Tab(text: 'SUITS & MELDS'),
                    Tab(text: 'MAAL VALUES'),
                    Tab(text: 'SHOW SCORING'),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: TabBarView(
                    children: [
                      _buildMeldsTab(),
                      _buildMaalTab(),
                      _buildScoringTab(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMeldsTab() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: QuantumSuit.values.map((s) {
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(99),
                  color: s.color.withValues(alpha: 0.14),
                  border: Border.all(color: s.color.withValues(alpha: 0.45)),
                ),
                child: Text(
                  '${s.glyph} ${s.label} (${s.classicName})',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: s.color,
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          const _RuleRow(
            title: '3 DECKS · 21 CARDS',
            desc:
                '156 standard cards + 6 Quantum Wilds (162 total). 21 cards dealt per player (2–5 players).',
          ),
          const _RuleRow(
            title: 'PURE SEQUENCE',
            desc:
                '3+ consecutive cards of the same suit with NO wilds (A-2-3 or Q-K-A allowed). Lock 3 Pure Sequences to trigger SYSTEM OVERRIDE & reveal the Tiplu.',
          ),
          const _RuleRow(
            title: 'TRIAL & TUNNEL',
            desc:
                'Trial = 3 same-rank cards of distinct suits. Tunnel = 3 identical cards (same suit & rank). Duble = pair of 2 identical cards.',
          ),
          const _RuleRow(
            title: 'TOUCH CONTROLS',
            desc:
                'Tap a card to select & lift; tap again to discard on your turn. Long-press & drag to reorder cards into custom groups.',
          ),
        ],
      ),
    );
  }

  Widget _buildMaalTab() {
    return const SingleChildScrollView(
      child: Column(
        children: [
          _RuleRow(
            title: 'TIPLU (+3 PTS · WILD)',
            desc:
                'Exact same suit and rank as the revealed card beneath the deck. Acts as a wildcard after override.',
          ),
          _RuleRow(
            title: 'POPLU (+2 PTS) / JHIPLU (+2 PTS)',
            desc:
                'Same suit as Tiplu, one rank above (Poplu, K→A wrap) or one rank below (Jhiplu, A→K wrap).',
          ),
          _RuleRow(
            title: 'ALTER (+5 PTS · WILD)',
            desc:
                'Same rank as Tiplu in the paired energy suit (Plasma↔Solar or Void↔Cryo).',
          ),
          _RuleRow(
            title: 'QUANTUM WILD (+2 PTS · WILD)',
            desc:
                'Printed joker cards substitute in sequences or trials once Tiplu is unlocked.',
          ),
          _RuleRow(
            title: 'MARRIAGE (+10) & TUNNEL (+5 / +15)',
            desc:
                'Holding Tiplu + Poplu + Jhiplu together awards +10. Three identical cards award +5 (+15 if Maal).',
          ),
        ],
      ),
    );
  }

  Widget _buildScoringTab() {
    return const SingleChildScrollView(
      child: Column(
        children: [
          _RuleRow(
            title: 'DECLARING SHOW',
            desc:
                'Once you lock 3 Pure Sequences (SYSTEM OVERRIDE), organize all 21 cards into valid sequences, trials, or tunnels (wilds allowed) and press DECLARE SHOW.',
          ),
          _RuleRow(
            title: 'BASE GAME PENALTY',
            desc:
                'Seen opponents (already revealed Tiplu) pay 3 pts to the winner. Unseen opponents pay 10 pts.',
          ),
          _RuleRow(
            title: 'ZERO-SUM MAAL SETTLEMENT',
            desc:
                'Every seen player counts their Maal total; unseen players count 0 Maal. Points settle pairwise so the table stays perfectly zero-sum every round.',
          ),
        ],
      ),
    );
  }
}

class _RuleRow extends StatelessWidget {
  const _RuleRow({required this.title, required this.desc});
  final String title;
  final String desc;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 5,
            height: 5,
            margin: const EdgeInsets.only(top: 6, right: 8),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: QuantumColors.cyanGlow,
            ),
          ),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: const TextStyle(
                  fontSize: 11.5,
                  height: 1.45,
                  color: QuantumColors.textSecondary,
                ),
                children: [
                  TextSpan(
                    text: '$title  —  ',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      color: QuantumColors.textPrimary,
                    ),
                  ),
                  TextSpan(text: desc),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

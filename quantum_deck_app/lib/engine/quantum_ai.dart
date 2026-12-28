import 'dart:math';

import '../models/card_model.dart';
import '../models/meld_model.dart';
import '../models/player_model.dart';
import 'marriage_rules.dart';

/// Smart offline AI decision maker for Quantum Deck bots.
class QuantumAi {
  QuantumAi._();

  static final Random _rng = Random();

  /// Decides whether a bot should draw the top discard card instead of the closed deck.
  static bool shouldTakeDiscard({
    required PlayerState bot,
    required QuantumCard topDiscard,
    required QuantumCard? tiplu,
    required BotDifficulty difficulty,
  }) {
    if (difficulty == BotDifficulty.rookie && _rng.nextDouble() < 0.25) {
      return false;
    }

    // Always grab printed wild jokers or high-value Maal if already seen Tiplu.
    if (topDiscard.isWildJoker) return true;
    if (bot.hasSeenTiplu) {
      final role = MarriageRules.maalRoleOf(topDiscard, tiplu);
      if (role != MaalRole.none) return true;
    }

    final baseEval = MarriageRules.evaluateHand(
      bot.hand,
      tiplu: tiplu,
      hasSeenTiplu: bot.hasSeenTiplu,
    );
    final testHand = [...bot.hand, topDiscard];
    final testEval = MarriageRules.evaluateHand(
      testHand,
      tiplu: tiplu,
      hasSeenTiplu: bot.hasSeenTiplu,
    );

    if (testEval.pureSequences > baseEval.pureSequences) return true;
    if (testEval.tunnels > baseEval.tunnels) return true;
    if (testEval.trials > baseEval.trials) return true;

    // Tactician / Apex also picks discard if it forms a close pair for a run.
    if (difficulty != BotDifficulty.rookie) {
      final synergy = bot.hand.any(
        (c) =>
            !c.isWildJoker &&
            c.suit == topDiscard.suit &&
            ((c.rank - topDiscard.rank).abs() <= 2),
      );
      if (synergy && _rng.nextDouble() < 0.55) return true;
    }

    return false;
  }

  /// Selects the safest, lowest-utility card from [bot.hand] to discard.
  static QuantumCard chooseDiscard({
    required PlayerState bot,
    required QuantumCard? tiplu,
    required BotDifficulty difficulty,
  }) {
    final eval = MarriageRules.evaluateHand(
      bot.hand,
      tiplu: tiplu,
      hasSeenTiplu: bot.hasSeenTiplu,
    );

    // Build set of card IDs currently participating in strong melds.
    final protectedIds = <String>{};
    for (final m in eval.melds) {
      if (m.type.isCompleteSet) {
        for (final c in m.cards) {
          protectedIds.add(c.id);
        }
      }
    }

    final candidates = bot.hand.where((c) => !c.isWildJoker).toList();
    if (candidates.isEmpty) return bot.hand.first;

    // Score each candidate (higher = more valuable to keep).
    candidates.sort((a, b) {
      final sa = _keepScore(a, bot, protectedIds, tiplu, eval);
      final sb = _keepScore(b, bot, protectedIds, tiplu, eval);
      return sa.compareTo(sb);
    });

    if (difficulty == BotDifficulty.rookie && candidates.length > 2) {
      return candidates[_rng.nextInt(min(3, candidates.length))];
    }
    return candidates.first;
  }

  static double _keepScore(
    QuantumCard card,
    PlayerState bot,
    Set<String> protectedIds,
    QuantumCard? tiplu,
    HandEvaluation eval,
  ) {
    var score = 0.0;
    if (protectedIds.contains(card.id)) score += 100;

    if (bot.hasSeenTiplu) {
      final role = MarriageRules.maalRoleOf(card, tiplu);
      score += role.points * 22;
    }

    for (final other in bot.hand) {
      if (other.id == card.id || other.isWildJoker) continue;
      if (other.suit == card.suit) {
        final dist = (other.rank - card.rank).abs();
        if (dist == 0) score += 14; // Duble / Tunnel potential
        if (dist == 1) score += 18; // Consecutive run potential
        if (dist == 2) score += 7; // Gap-1 run potential
      } else if (other.rank == card.rank) {
        score += 10; // Trial potential
      }
    }

    // Slight preference to shed isolated high cards (A/K/Q) only if unconnected.
    if (card.rank >= 11) score -= 1.0;
    return score;
  }
}

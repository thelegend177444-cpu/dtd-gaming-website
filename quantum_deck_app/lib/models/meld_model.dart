import 'card_model.dart';

enum MeldType {
  pureSequence,
  impureSequence,
  trial,
  tunnel,
  duble,
  unmatched,
}

extension MeldTypeX on MeldType {
  String get label {
    switch (this) {
      case MeldType.pureSequence:
        return 'PURE SEQ';
      case MeldType.impureSequence:
        return 'SEQUENCE';
      case MeldType.trial:
        return 'TRIAL';
      case MeldType.tunnel:
        return 'TUNNEL';
      case MeldType.duble:
        return 'DUBLE';
      case MeldType.unmatched:
        return 'LOOSE';
    }
  }

  bool get isPureMeld =>
      this == MeldType.pureSequence || this == MeldType.tunnel;

  bool get isCompleteSet =>
      this != MeldType.unmatched && this != MeldType.duble;
}

class MeldGroup {
  const MeldGroup({
    required this.type,
    required this.cards,
  });

  final MeldType type;
  final List<QuantumCard> cards;
}

/// Breakdown of a player's Maal value once the Tiplu is revealed.
class MaalBreakdown {
  const MaalBreakdown({
    this.tipluCount = 0,
    this.popluCount = 0,
    this.jhipluCount = 0,
    this.alterCount = 0,
    this.manCount = 0,
    this.tunnelBonus = 0,
    this.marriageBonus = 0,
  });

  final int tipluCount;
  final int popluCount;
  final int jhipluCount;
  final int alterCount;
  final int manCount;
  final int tunnelBonus;
  final int marriageBonus;

  int get tipluPoints => tipluCount * MaalRole.tiplu.points;
  int get popluPoints => popluCount * MaalRole.poplu.points;
  int get jhipluPoints => jhipluCount * MaalRole.jhiplu.points;
  int get alterPoints => alterCount * MaalRole.alter.points;
  int get manPoints => manCount * MaalRole.man.points;

  int get total =>
      tipluPoints +
      popluPoints +
      jhipluPoints +
      alterPoints +
      manPoints +
      tunnelBonus +
      marriageBonus;

  bool get hasMarriage => marriageBonus > 0;
}

/// Result of analyzing a 21-card hand against Nepali Marriage rules.
class HandEvaluation {
  const HandEvaluation({
    required this.melds,
    required this.pureSequences,
    required this.tunnels,
    required this.trials,
    required this.dubles,
    required this.unmatched,
    required this.canLockOverride,
    required this.canDeclareShow,
  });

  final List<MeldGroup> melds;
  final int pureSequences;
  final int tunnels;
  final int trials;
  final int dubles;
  final List<QuantumCard> unmatched;

  /// True when player holds 3+ Pure Sequences (triggers SYSTEM OVERRIDE).
  final bool canLockOverride;

  /// True when all 21 cards form valid melds (and player has locked 3 pure sequences).
  final bool canDeclareShow;
}

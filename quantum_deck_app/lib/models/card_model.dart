import 'package:material_ui/material_ui.dart';
import '../theme/quantum_theme.dart';

/// Four futuristic suits mapped 1:1 to classic playing card suits.
enum QuantumSuit {
  plasma, // Hearts
  solar, // Diamonds
  voidSuit, // Spades
  cryo, // Clubs
}

extension QuantumSuitX on QuantumSuit {
  String get label {
    switch (this) {
      case QuantumSuit.plasma:
        return 'PLASMA';
      case QuantumSuit.solar:
        return 'SOLAR';
      case QuantumSuit.voidSuit:
        return 'VOID';
      case QuantumSuit.cryo:
        return 'CRYO';
    }
  }

  String get classicName {
    switch (this) {
      case QuantumSuit.plasma:
        return 'Hearts';
      case QuantumSuit.solar:
        return 'Diamonds';
      case QuantumSuit.voidSuit:
        return 'Spades';
      case QuantumSuit.cryo:
        return 'Clubs';
    }
  }

  String get glyph {
    switch (this) {
      case QuantumSuit.plasma:
        return '♥';
      case QuantumSuit.solar:
        return '♦';
      case QuantumSuit.voidSuit:
        return '♠';
      case QuantumSuit.cryo:
        return '♣';
    }
  }

  Color get color {
    switch (this) {
      case QuantumSuit.plasma:
        return QuantumColors.plasma;
      case QuantumSuit.solar:
        return QuantumColors.solar;
      case QuantumSuit.voidSuit:
        return QuantumColors.voidSuit;
      case QuantumSuit.cryo:
        return QuantumColors.cryo;
    }
  }

  /// Warm/red energy family (Plasma/Solar) vs Cool/dark energy family (Void/Cryo).
  bool get isWarmFamily =>
      this == QuantumSuit.plasma || this == QuantumSuit.solar;

  /// Paired Alter suit (same color family, different suit).
  QuantumSuit get alterSuit {
    switch (this) {
      case QuantumSuit.plasma:
        return QuantumSuit.solar;
      case QuantumSuit.solar:
        return QuantumSuit.plasma;
      case QuantumSuit.voidSuit:
        return QuantumSuit.cryo;
      case QuantumSuit.cryo:
        return QuantumSuit.voidSuit;
    }
  }
}

/// Role assigned to a card relative to the revealed Tiplu (Maal card).
enum MaalRole {
  none,
  tiplu, // Exact same suit & rank: 3 pts (wild)
  poplu, // Same suit, rank + 1: 2 pts
  jhiplu, // Same suit, rank - 1: 2 pts
  alter, // Same color family (different suit), same rank: 5 pts
  man, // Printed Quantum Wild / Joker: 2 pts (wild)
}

extension MaalRoleX on MaalRole {
  String get shortTag {
    switch (this) {
      case MaalRole.none:
        return '';
      case MaalRole.tiplu:
        return 'TIPLU';
      case MaalRole.poplu:
        return 'POPLU';
      case MaalRole.jhiplu:
        return 'JHIPLU';
      case MaalRole.alter:
        return 'ALTER';
      case MaalRole.man:
        return 'WILD';
    }
  }

  int get points {
    switch (this) {
      case MaalRole.none:
        return 0;
      case MaalRole.tiplu:
        return 3;
      case MaalRole.poplu:
        return 2;
      case MaalRole.jhiplu:
        return 2;
      case MaalRole.alter:
        return 5;
      case MaalRole.man:
        return 2;
    }
  }

  bool get isWild => this == MaalRole.tiplu || this == MaalRole.man || this == MaalRole.alter;
}

/// Immutable representation of one card instance from the 3-deck Quantum shoe.
class QuantumCard {
  const QuantumCard({
    required this.id,
    required this.deckIndex,
    required this.suit,
    required this.rank, // 1 = A, 2..10, 11 = J, 12 = Q, 13 = K, 0 = Quantum Joker
    this.isWildJoker = false,
  });

  /// Unique instance ID across the 3-deck shoe (e.g. "d1_plasma_12").
  final String id;
  final int deckIndex;
  final QuantumSuit suit;
  final int rank;
  final bool isWildJoker;

  String get rankLabel {
    if (isWildJoker || rank == 0) return 'Q';
    switch (rank) {
      case 1:
        return 'A';
      case 11:
        return 'J';
      case 12:
        return 'Q';
      case 13:
        return 'K';
      default:
        return '$rank';
    }
  }

  String get displayCode => isWildJoker ? 'JKR' : '$rankLabel${suit.glyph}';

  /// Key for identifying identical cards (Tunnel / Duble detection).
  String get identityKey => isWildJoker ? 'joker' : '${suit.name}_$rank';

  /// Higher face score used when sorting by value (Ace high = 14).
  int get valueSortRank {
    if (isWildJoker) return 15;
    if (rank == 1) return 14;
    return rank;
  }

  bool matchesIdentity(QuantumCard other) => identityKey == other.identityKey;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is QuantumCard && other.id == id);

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'QuantumCard($displayCode#$deckIndex)';
}

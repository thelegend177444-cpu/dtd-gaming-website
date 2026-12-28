import 'card_model.dart';
import 'meld_model.dart';

enum GamePhase {
  lobby,
  dealing,
  playing,
  showTally,
}

enum TurnStage {
  draw,
  discard,
}

enum SortMode {
  suit,
  sequence,
  value,
}

enum BotDifficulty {
  rookie,
  tactician,
  apex,
}

extension BotDifficultyX on BotDifficulty {
  String get label {
    switch (this) {
      case BotDifficulty.rookie:
        return 'STANDARD';
      case BotDifficulty.tactician:
        return 'TACTICAL';
      case BotDifficulty.apex:
        return 'APEX AI';
    }
  }
}

class PlayerState {
  PlayerState({
    required this.id,
    required this.name,
    required this.callsign,
    required this.isHuman,
    required List<QuantumCard> hand,
    this.hasSeenTiplu = false,
    this.totalScore = 0,
  }) : hand = List<QuantumCard>.from(hand);

  final String id;
  final String name;
  final String callsign;
  final bool isHuman;
  List<QuantumCard> hand;

  /// True once the player locks 3 pure sequences ("SYSTEM OVERRIDE") and reveals Tiplu.
  bool hasSeenTiplu;

  /// Cumulative match points across rounds.
  int totalScore;

  /// Current hand analysis cache (updated after every draw/discard/sort).
  HandEvaluation? lastEvaluation;
  MaalBreakdown lastMaal = const MaalBreakdown();
}

class RoundScoreEntry {
  const RoundScoreEntry({
    required this.playerId,
    required this.name,
    required this.callsign,
    required this.isWinner,
    required this.hasSeenTiplu,
    required this.maal,
    required this.gameDelta,
    required this.maalDelta,
    required this.roundDelta,
    required this.newTotal,
  });

  final String playerId;
  final String name;
  final String callsign;
  final bool isWinner;
  final bool hasSeenTiplu;
  final MaalBreakdown maal;
  final int gameDelta;
  final int maalDelta;
  final int roundDelta;
  final int newTotal;
}

class GameSettings {
  const GameSettings({
    this.playerCount = 4,
    this.difficulty = BotDifficulty.tactician,
    this.soundEnabled = true,
    this.hapticsEnabled = true,
    this.turnSeconds = 30,
  });

  final int playerCount; // 2..5
  final BotDifficulty difficulty;
  final bool soundEnabled;
  final bool hapticsEnabled;
  final int turnSeconds;

  GameSettings copyWith({
    int? playerCount,
    BotDifficulty? difficulty,
    bool? soundEnabled,
    bool? hapticsEnabled,
    int? turnSeconds,
  }) {
    return GameSettings(
      playerCount: (playerCount ?? this.playerCount).clamp(2, 5),
      difficulty: difficulty ?? this.difficulty,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      turnSeconds: turnSeconds ?? this.turnSeconds,
    );
  }
}

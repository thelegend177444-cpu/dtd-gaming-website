import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/card_model.dart';
import '../models/player_model.dart';
import '../services/audio_haptics.dart';
import 'marriage_rules.dart';
import 'quantum_ai.dart';

/// Describes a transient card flight between deck/discard and a seat.
class CardFlightEvent {
  CardFlightEvent({
    required this.card,
    required this.fromDiscard,
    required this.isDraw,
    required this.playerIndex,
    required this.seq,
  });

  final QuantumCard card;
  final bool fromDiscard;
  final bool isDraw;
  final int playerIndex;
  final int seq;
}

class QuantumGameController extends ChangeNotifier {
  QuantumGameController({AudioHapticsService? feedback})
      : feedback = feedback ?? AudioHapticsService();

  final AudioHapticsService feedback;
  final Random _rng = Random();

  static const List<({String name, String callsign})> _botRoster = [
    (name: 'NOVA-7', callsign: 'UNIT 02'),
    (name: 'KESTREL', callsign: 'UNIT 03'),
    (name: 'AETHER', callsign: 'UNIT 04'),
    (name: 'VORTEX', callsign: 'UNIT 05'),
  ];

  GameSettings settings = const GameSettings();
  GamePhase phase = GamePhase.lobby;
  TurnStage turnStage = TurnStage.draw;

  List<PlayerState> players = [];
  List<QuantumCard> drawPile = [];
  List<QuantumCard> discardPile = [];
  QuantumCard? tipluCard;

  int currentPlayerIndex = 0;
  int roundNumber = 1;
  int remainingSeconds = 30;
  String statusBanner = 'AWAITING PROTOCOL';

  /// Selected card ID in the human player's fanned hand.
  String? selectedCardId;

  /// Active transient visual events.
  bool showOverrideLaser = false;
  bool showTipluReveal = false;
  String? overrideActorName;
  CardFlightEvent? lastFlight;
  int _flightSeq = 0;

  /// Custom visual separator indices (after drag-and-drop grouping).
  final Set<int> groupSplits = <int>{};

  /// Round settlement table shown after SHOW.
  List<RoundScoreEntry> lastSettlement = [];
  int? lastWinnerIndex;

  Timer? _turnTimer;
  Timer? _botTimer;
  Timer? _fxTimer;

  PlayerState? get humanPlayer =>
      players.isNotEmpty ? players.first : null;

  PlayerState? get currentPlayer =>
      players.isNotEmpty ? players[currentPlayerIndex] : null;

  QuantumCard? get topDiscard =>
      discardPile.isNotEmpty ? discardPile.last : null;

  bool get isHumanTurn =>
      phase == GamePhase.playing &&
      players.isNotEmpty &&
      currentPlayerIndex == 0;

  void updateSettings(GameSettings next) {
    settings = next;
    feedback.sync(sound: next.soundEnabled, haptics: next.hapticsEnabled);
    notifyListeners();
  }

  void toggleSound() {
    updateSettings(settings.copyWith(soundEnabled: !settings.soundEnabled));
    feedback.cardTap();
  }

  void toggleHaptics() {
    updateSettings(settings.copyWith(hapticsEnabled: !settings.hapticsEnabled));
    feedback.cardTap();
  }

  void startNewMatch({int? playerCount, BotDifficulty? difficulty}) {
    if (playerCount != null || difficulty != null) {
      settings = settings.copyWith(
        playerCount: playerCount ?? settings.playerCount,
        difficulty: difficulty ?? settings.difficulty,
      );
    }
    feedback.sync(
      sound: settings.soundEnabled,
      haptics: settings.hapticsEnabled,
    );
    roundNumber = 1;
    players = [
      PlayerState(
        id: 'human',
        name: 'COMMANDER',
        callsign: 'YOU',
        isHuman: true,
        hand: const [],
      ),
      for (var i = 0; i < settings.playerCount - 1; i++)
        PlayerState(
          id: 'bot_$i',
          name: _botRoster[i].name,
          callsign: _botRoster[i].callsign,
          isHuman: false,
          hand: const [],
        ),
    ];
    _dealRound();
  }

  void nextRound() {
    roundNumber++;
    _dealRound();
  }

  void returnToLobby() {
    _cancelTimers();
    phase = GamePhase.lobby;
    showOverrideLaser = false;
    showTipluReveal = false;
    selectedCardId = null;
    notifyListeners();
  }

  void _dealRound() {
    _cancelTimers();
    final shoe = MarriageRules.buildShoe(rng: _rng);
    tipluCard = MarriageRules.pickTiplu(shoe);
    discardPile = [shoe.removeLast()];
    drawPile = shoe;

    for (final p in players) {
      final dealt = <QuantumCard>[];
      for (var i = 0; i < MarriageRules.cardsPerHand; i++) {
        dealt.add(drawPile.removeLast());
      }
      p.hand = MarriageRules.sortHand(dealt, SortMode.suit);
      p.hasSeenTiplu = false;
    }

    currentPlayerIndex = (roundNumber - 1) % players.length;
    turnStage = TurnStage.draw;
    selectedCardId = null;
    lastSettlement = [];
    lastWinnerIndex = null;
    showOverrideLaser = false;
    showTipluReveal = false;
    groupSplits.clear();
    phase = GamePhase.playing;

    _recomputeAllEvaluations();
    _beginTurn();
    feedback.cardDraw();
    notifyListeners();
  }

  void _recomputeAllEvaluations() {
    for (final p in players) {
      p.lastEvaluation = MarriageRules.evaluateHand(
        p.hand,
        tiplu: tipluCard,
        hasSeenTiplu: p.hasSeenTiplu,
      );
      p.lastMaal = MarriageRules.calculateMaal(
        p.hand,
        tipluCard,
        hasSeenTiplu: p.hasSeenTiplu,
      );
    }
  }

  void _beginTurn() {
    _turnTimer?.cancel();
    _botTimer?.cancel();
    turnStage = TurnStage.draw;
    remainingSeconds = settings.turnSeconds;

    final active = currentPlayer;
    if (active == null) return;
    statusBanner = active.isHuman
        ? 'YOUR TURN · DRAW CARD'
        : '${active.name} ANALYZING...';

    _turnTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (phase != GamePhase.playing) {
        timer.cancel();
        return;
      }
      remainingSeconds--;
      if (remainingSeconds <= 0) {
        timer.cancel();
        _handleTurnTimeout();
      }
      notifyListeners();
    });

    if (!active.isHuman) {
      _botTimer = Timer(
        Duration(milliseconds: 650 + _rng.nextInt(550)),
        () => _runBotTurn(active),
      );
    }
  }

  void _handleTurnTimeout() {
    final active = currentPlayer;
    if (active == null || phase != GamePhase.playing) return;
    if (active.isHuman) {
      if (turnStage == TurnStage.draw) {
        drawFromDeck();
      }
      if (turnStage == TurnStage.discard && active.hand.isNotEmpty) {
        final pick = QuantumAi.chooseDiscard(
          bot: active,
          tiplu: tipluCard,
          difficulty: BotDifficulty.tactician,
        );
        discardCard(pick.id);
      }
    }
  }

  void _ensureDrawPile() {
    if (drawPile.isNotEmpty) return;
    if (discardPile.length <= 1) {
      // Emergency reshuffle fresh shoe if somehow exhausted.
      drawPile = MarriageRules.buildShoe(rng: _rng);
      return;
    }
    final top = discardPile.removeLast();
    drawPile = List<QuantumCard>.from(discardPile)..shuffle(_rng);
    discardPile = [top];
  }

  // ---- Human actions ----

  void drawFromDeck() {
    if (!isHumanTurn || turnStage != TurnStage.draw) return;
    _ensureDrawPile();
    final card = drawPile.removeLast();
    humanPlayer!.hand.add(card);
    selectedCardId = card.id;
    turnStage = TurnStage.discard;
    statusBanner = 'SELECT CARD TO DISCARD';
    _emitFlight(card, fromDiscard: false, isDraw: true, playerIndex: 0);
    feedback.cardDraw();
    _recomputeAllEvaluations();
    notifyListeners();
  }

  void drawFromDiscard() {
    if (!isHumanTurn || turnStage != TurnStage.draw || discardPile.isEmpty) {
      return;
    }
    final card = discardPile.removeLast();
    humanPlayer!.hand.add(card);
    selectedCardId = card.id;
    turnStage = TurnStage.discard;
    statusBanner = 'SELECT CARD TO DISCARD';
    _emitFlight(card, fromDiscard: true, isDraw: true, playerIndex: 0);
    feedback.cardDraw();
    _recomputeAllEvaluations();
    notifyListeners();
  }

  void selectCard(String cardId) {
    if (selectedCardId == cardId) {
      if (isHumanTurn && turnStage == TurnStage.discard) {
        discardCard(cardId);
      } else {
        selectedCardId = null;
        feedback.cardTap();
        notifyListeners();
      }
      return;
    }
    selectedCardId = cardId;
    feedback.cardTap();
    notifyListeners();
  }

  void discardCard(String cardId) {
    if (!isHumanTurn || turnStage != TurnStage.discard) return;
    final hand = humanPlayer!.hand;
    final idx = hand.indexWhere((c) => c.id == cardId);
    if (idx == -1) return;

    final card = hand.removeAt(idx);
    discardPile.add(card);
    selectedCardId = null;
    _emitFlight(card, fromDiscard: false, isDraw: false, playerIndex: 0);
    feedback.cardDiscard();
    _recomputeAllEvaluations();
    _advanceTurn();
  }

  /// Drag-and-drop reorder within the human player's fanned hand.
  void reorderHandCard(int fromIndex, int toIndex) {
    final hand = humanPlayer?.hand;
    if (hand == null) return;
    if (fromIndex < 0 ||
        fromIndex >= hand.length ||
        toIndex < 0 ||
        toIndex >= hand.length ||
        fromIndex == toIndex) {
      return;
    }
    final card = hand.removeAt(fromIndex);
    hand.insert(toIndex, card);
    selectedCardId = card.id;
    feedback.sortSnap();
    notifyListeners();
  }

  /// Toggles a visual group divider after [cardIndex] in the player's hand.
  void toggleGroupSplit(int cardIndex) {
    if (groupSplits.contains(cardIndex)) {
      groupSplits.remove(cardIndex);
    } else {
      groupSplits.add(cardIndex);
    }
    feedback.cardTap();
    notifyListeners();
  }

  void autoSortHuman(SortMode mode) {
    final p = humanPlayer;
    if (p == null) return;
    p.hand = MarriageRules.sortHand(
      p.hand,
      mode,
      tiplu: tipluCard,
      hasSeenTiplu: p.hasSeenTiplu,
    );
    groupSplits.clear();
    if (mode == SortMode.sequence && p.lastEvaluation != null) {
      var cursor = 0;
      for (final m in p.lastEvaluation!.melds) {
        cursor += m.cards.length;
        if (cursor < p.hand.length) {
          groupSplits.add(cursor - 1);
        }
      }
    }
    feedback.sortSnap();
    statusBanner = 'HAND SORTED · ${mode.name.toUpperCase()}';
    notifyListeners();
  }

  /// Triggers "SYSTEM OVERRIDE" laser sweep and reveals the Tiplu card
  /// once the player holds 3 pure sequences.
  bool lockOverrideAndRevealTiplu() {
    final p = humanPlayer;
    if (p == null || p.hasSeenTiplu) return false;
    final eval = MarriageRules.evaluateHand(
      p.hand,
      tiplu: tipluCard,
      hasSeenTiplu: false,
    );
    if (!eval.canLockOverride) return false;

    p.hasSeenTiplu = true;
    overrideActorName = p.name;
    showOverrideLaser = true;
    showTipluReveal = true;
    statusBanner = 'SYSTEM OVERRIDE · TIPLU REVEALED';
    feedback.systemOverride();
    _recomputeAllEvaluations();
    notifyListeners();

    _fxTimer?.cancel();
    _fxTimer = Timer(const Duration(milliseconds: 2400), () {
      showOverrideLaser = false;
      notifyListeners();
    });
    return true;
  }

  void dismissTipluReveal() {
    showTipluReveal = false;
    notifyListeners();
  }

  bool declareHumanShow() {
    final p = humanPlayer;
    if (p == null || phase != GamePhase.playing) return false;
    final eval = MarriageRules.evaluateHand(
      p.hand,
      tiplu: tipluCard,
      hasSeenTiplu: p.hasSeenTiplu,
    );
    if (!eval.canDeclareShow) return false;
    _finishRound(0);
    return true;
  }

  /// Quick debug-friendly/practice helper: lets a human player inspect the
  /// rules modal or resign a round cleanly into SHOW tally using best hand.
  void finishRoundEarly() {
    if (phase != GamePhase.playing || players.isEmpty) return;
    var bestIdx = 0;
    var bestScore = -1;
    for (var i = 0; i < players.length; i++) {
      final eval = players[i].lastEvaluation;
      final score = (eval?.pureSequences ?? 0) * 10 +
          (eval?.tunnels ?? 0) * 8 +
          (eval?.trials ?? 0) * 5 +
          (players[i].hasSeenTiplu ? 20 : 0);
      if (score > bestScore) {
        bestScore = score;
        bestIdx = i;
      }
    }
    _finishRound(bestIdx);
  }

  // ---- Bot turns ----

  void _runBotTurn(PlayerState bot) {
    if (phase != GamePhase.playing || currentPlayer?.id != bot.id) return;

    // Step 1: Draw from discard or closed deck
    final top = topDiscard;
    final takeDiscard = top != null &&
        QuantumAi.shouldTakeDiscard(
          bot: bot,
          topDiscard: top,
          tiplu: tipluCard,
          difficulty: settings.difficulty,
        );

    final QuantumCard drawn;
    if (takeDiscard && discardPile.isNotEmpty) {
      drawn = discardPile.removeLast();
      _emitFlight(
        drawn,
        fromDiscard: true,
        isDraw: true,
        playerIndex: currentPlayerIndex,
      );
    } else {
      _ensureDrawPile();
      drawn = drawPile.removeLast();
      _emitFlight(
        drawn,
        fromDiscard: false,
        isDraw: true,
        playerIndex: currentPlayerIndex,
      );
    }
    bot.hand.add(drawn);
    _recomputeAllEvaluations();

    // Step 2: Lock override if bot has 3 pure sequences
    final evalAfterDraw = MarriageRules.evaluateHand(
      bot.hand,
      tiplu: tipluCard,
      hasSeenTiplu: bot.hasSeenTiplu,
    );
    if (!bot.hasSeenTiplu && evalAfterDraw.canLockOverride) {
      bot.hasSeenTiplu = true;
      overrideActorName = bot.name;
      showOverrideLaser = true;
      statusBanner = '${bot.name} LOCKED 3 PURE · OVERRIDE';
      feedback.systemOverride();
      _fxTimer?.cancel();
      _fxTimer = Timer(const Duration(milliseconds: 1800), () {
        showOverrideLaser = false;
        notifyListeners();
      });
    }

    notifyListeners();

    // Step 3: Discard and possibly declare SHOW
    _botTimer = Timer(const Duration(milliseconds: 700), () {
      if (phase != GamePhase.playing || currentPlayer?.id != bot.id) return;
      final drop = QuantumAi.chooseDiscard(
        bot: bot,
        tiplu: tipluCard,
        difficulty: settings.difficulty,
      );
      bot.hand.remove(drop);
      discardPile.add(drop);
      _emitFlight(
        drop,
        fromDiscard: false,
        isDraw: false,
        playerIndex: currentPlayerIndex,
      );
      _recomputeAllEvaluations();

      final evalAfterDiscard = MarriageRules.evaluateHand(
        bot.hand,
        tiplu: tipluCard,
        hasSeenTiplu: bot.hasSeenTiplu,
      );
      if (evalAfterDiscard.canDeclareShow) {
        _finishRound(currentPlayerIndex);
        return;
      }
      _advanceTurn();
    });
  }

  void _advanceTurn() {
    currentPlayerIndex = (currentPlayerIndex + 1) % players.length;
    _beginTurn();
    notifyListeners();
  }

  void _finishRound(int winnerIndex) {
    _cancelTimers();
    lastWinnerIndex = winnerIndex;
    lastSettlement = MarriageRules.settleRound(
      players: players,
      winnerIndex: winnerIndex,
      tiplu: tipluCard,
    );
    phase = GamePhase.showTally;
    showOverrideLaser = false;
    showTipluReveal = false;
    statusBanner = '${players[winnerIndex].name} DECLARED SHOW';
    feedback.showVictory();
    notifyListeners();
  }

  void _emitFlight(
    QuantumCard card, {
    required bool fromDiscard,
    required bool isDraw,
    required int playerIndex,
  }) {
    _flightSeq++;
    lastFlight = CardFlightEvent(
      card: card,
      fromDiscard: fromDiscard,
      isDraw: isDraw,
      playerIndex: playerIndex,
      seq: _flightSeq,
    );
  }

  void _cancelTimers() {
    _turnTimer?.cancel();
    _botTimer?.cancel();
    _fxTimer?.cancel();
  }

  @override
  void dispose() {
    _cancelTimers();
    super.dispose();
  }
}

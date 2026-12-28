import 'dart:math';

import '../models/card_model.dart';
import '../models/meld_model.dart';
import '../models/player_model.dart';

/// Pure Nepali 21-Card Marriage rules engine.
///
/// Supports:
/// - 3-deck Quantum shoe (156 standard cards + 6 Quantum Wilds = 162 cards)
/// - 21 cards dealt per player (2–5 players)
/// - Pure Sequence, Impure Sequence, Trial, Tunnel, and Duble detection
/// - Maal scoring: Tiplu (3), Poplu (2), Jhiplu (2), Alter (5), Wild/Man (2),
///   Tunnel bonus (+5, or +15 for Maal tunnel), and Marriage combo (+10).
/// - Zero-sum SHOW point settlement across Seen & Unseen opponents.
class MarriageRules {
  MarriageRules._();

  static const int cardsPerHand = 21;
  static const int requiredPureSequences = 3;
  static const int seenGamePenalty = 3;
  static const int unseenGamePenalty = 10;
  static const int deckCount = 3;
  static const int wildJokersPerDeck = 2;

  /// Builds a fresh 3-deck Quantum shoe (162 cards total).
  static List<QuantumCard> buildShoe({Random? rng}) {
    final cards = <QuantumCard>[];
    for (var deck = 0; deck < deckCount; deck++) {
      for (final suit in QuantumSuit.values) {
        for (var rank = 1; rank <= 13; rank++) {
          cards.add(
            QuantumCard(
              id: 'd${deck}_${suit.name}_$rank',
              deckIndex: deck,
              suit: suit,
              rank: rank,
            ),
          );
        }
      }
      for (var w = 0; w < wildJokersPerDeck; w++) {
        cards.add(
          QuantumCard(
            id: 'd${deck}_wild_$w',
            deckIndex: deck,
            suit: w.isEven ? QuantumSuit.cryo : QuantumSuit.plasma,
            rank: 0,
            isWildJoker: true,
          ),
        );
      }
    }
    cards.shuffle(rng ?? Random());
    return cards;
  }

  /// Picks a non-joker card to serve as the hidden Tiplu under the deck.
  static QuantumCard pickTiplu(List<QuantumCard> drawPile) {
    final idx = drawPile.lastIndexWhere((c) => !c.isWildJoker);
    if (idx == -1) {
      return drawPile.removeLast();
    }
    return drawPile.removeAt(idx);
  }

  /// Computes rank + 1 with K (13) -> A (1) wrap.
  static int nextRank(int rank) => rank >= 13 ? 1 : rank + 1;

  /// Computes rank - 1 with A (1) -> K (13) wrap.
  static int prevRank(int rank) => rank <= 1 ? 13 : rank - 1;

  /// Returns the Maal role of [card] relative to [tiplu].
  static MaalRole maalRoleOf(QuantumCard card, QuantumCard? tiplu) {
    if (card.isWildJoker) return MaalRole.man;
    if (tiplu == null || tiplu.isWildJoker) return MaalRole.none;

    if (card.suit == tiplu.suit) {
      if (card.rank == tiplu.rank) return MaalRole.tiplu;
      if (card.rank == nextRank(tiplu.rank)) return MaalRole.poplu;
      if (card.rank == prevRank(tiplu.rank)) return MaalRole.jhiplu;
    } else if (card.suit == tiplu.suit.alterSuit && card.rank == tiplu.rank) {
      return MaalRole.alter;
    }
    return MaalRole.none;
  }

  /// True if [card] can substitute as a wildcard once Tiplu is revealed.
  static bool isWildCard(QuantumCard card, QuantumCard? tiplu, bool seenTiplu) {
    if (card.isWildJoker) return true;
    if (!seenTiplu || tiplu == null) return false;
    final role = maalRoleOf(card, tiplu);
    return role == MaalRole.tiplu || role == MaalRole.alter;
  }

  /// Calculates full Maal breakdown for a player's hand.
  /// Unseen players always score 0 Maal.
  static MaalBreakdown calculateMaal(
    List<QuantumCard> hand,
    QuantumCard? tiplu, {
    required bool hasSeenTiplu,
  }) {
    if (!hasSeenTiplu || tiplu == null) {
      return const MaalBreakdown();
    }

    var tipluCount = 0;
    var popluCount = 0;
    var jhipluCount = 0;
    var alterCount = 0;
    var manCount = 0;
    final identityCounts = <String, int>{};
    final identityCard = <String, QuantumCard>{};

    for (final card in hand) {
      final role = maalRoleOf(card, tiplu);
      switch (role) {
        case MaalRole.tiplu:
          tipluCount++;
          break;
        case MaalRole.poplu:
          popluCount++;
          break;
        case MaalRole.jhiplu:
          jhipluCount++;
          break;
        case MaalRole.alter:
          alterCount++;
          break;
        case MaalRole.man:
          manCount++;
          break;
        case MaalRole.none:
          break;
      }
      if (!card.isWildJoker) {
        identityCounts[card.identityKey] =
            (identityCounts[card.identityKey] ?? 0) + 1;
        identityCard[card.identityKey] = card;
      }
    }

    // Tunnel bonus: 3 identical cards (+5 normal, +15 if Maal card)
    var tunnelBonus = 0;
    for (final entry in identityCounts.entries) {
      if (entry.value >= 3) {
        final sample = identityCard[entry.key]!;
        final role = maalRoleOf(sample, tiplu);
        tunnelBonus += role == MaalRole.none ? 5 : 15;
      }
    }

    // Marriage bonus: holding at least one Tiplu + Poplu + Jhiplu of Tiplu suit
    final marriageBonus =
        (tipluCount > 0 && popluCount > 0 && jhipluCount > 0) ? 10 : 0;

    return MaalBreakdown(
      tipluCount: tipluCount,
      popluCount: popluCount,
      jhipluCount: jhipluCount,
      alterCount: alterCount,
      manCount: manCount,
      tunnelBonus: tunnelBonus,
      marriageBonus: marriageBonus,
    );
  }

  /// Evaluates a hand into optimal melds (Pure Sequences, Tunnels, Impure
  /// Sequences, Trials, Dubles, Loose cards) and checks Override / SHOW eligibility.
  static HandEvaluation evaluateHand(
    List<QuantumCard> hand, {
    QuantumCard? tiplu,
    bool hasSeenTiplu = false,
  }) {
    final pureFirst = _evaluateWithStrategy(
      hand,
      tiplu: tiplu,
      hasSeenTiplu: hasSeenTiplu,
      tunnelsAndTrialsFirst: false,
    );
    if (pureFirst.canDeclareShow) return pureFirst;

    final trialsFirst = _evaluateWithStrategy(
      hand,
      tiplu: tiplu,
      hasSeenTiplu: hasSeenTiplu,
      tunnelsAndTrialsFirst: true,
    );

    if (trialsFirst.canDeclareShow) return trialsFirst;

    // Exact bounded backtracking fallback for legitimately overlapping 21-card hands
    // (e.g., Plasma 2-3-4 paired with Solar/Void/Cryo 4-4-4).
    if (hand.length == cardsPerHand) {
      final exact = _findExactNaturalPartition(hand);
      if (exact != null) {
        final pureCount =
            exact.where((m) => m.type == MeldType.pureSequence).length;
        final tunnelCount =
            exact.where((m) => m.type == MeldType.tunnel).length;
        final trialCount = exact.where((m) => m.type == MeldType.trial).length;
        final canLock = pureCount >= requiredPureSequences;
        return HandEvaluation(
          melds: exact,
          pureSequences: pureCount,
          tunnels: tunnelCount,
          trials: trialCount,
          dubles: 0,
          unmatched: const [],
          canLockOverride: canLock,
          canDeclareShow: hasSeenTiplu && canLock,
        );
      }
    }

    if (trialsFirst.canLockOverride && !pureFirst.canLockOverride) {
      return trialsFirst;
    }
    if (pureFirst.canLockOverride && !trialsFirst.canLockOverride) {
      return pureFirst;
    }
    if (trialsFirst.unmatched.length < pureFirst.unmatched.length) {
      return trialsFirst;
    }
    if (trialsFirst.unmatched.length == pureFirst.unmatched.length &&
        trialsFirst.pureSequences > pureFirst.pureSequences) {
      return trialsFirst;
    }
    return pureFirst;
  }

  /// Exact depth-7 backtracking search for a disjoint partition of [hand] into
  /// 3-card Pure Sequences, Tunnels, and Natural Trials.
  static List<MeldGroup>? _findExactNaturalPartition(List<QuantumCard> hand) {
    if (hand.isEmpty || hand.length % 3 != 0) return null;
    if (hand.any((c) => c.isWildJoker)) return null;

    var nodesLeft = 2000;

    List<MeldGroup>? search(List<QuantumCard> pool) {
      if (pool.isEmpty) return <MeldGroup>[];
      if (nodesLeft <= 0) return null;
      nodesLeft--;

      final anchor = pool.first;
      final candidates = _candidateMeldsFor(anchor, pool);
      for (final meld in candidates) {
        final next = List<QuantumCard>.from(pool);
        for (final c in meld.cards) {
          next.remove(c);
        }
        final rest = search(next);
        if (rest != null) {
          return [meld, ...rest];
        }
      }
      return null;
    }

    return search(List<QuantumCard>.from(hand));
  }

  static List<MeldGroup> _candidateMeldsFor(
    QuantumCard anchor,
    List<QuantumCard> pool,
  ) {
    final results = <MeldGroup>[];
    final seenSignatures = <String>{};

    void addIfUnique(MeldType type, List<QuantumCard> cards) {
      final ids = cards.map((c) => c.identityKey).toList()..sort();
      final sig = '${type.index}:${ids.join(',')}';
      if (seenSignatures.add(sig)) {
        results.add(MeldGroup(type: type, cards: cards));
      }
    }

    // 1. Pure sequences containing anchor
    final sameSuit = <int, QuantumCard>{};
    for (final c in pool) {
      if (!identical(c, anchor) && c.suit == anchor.suit) {
        sameSuit.putIfAbsent(c.rank, () => c);
      }
    }
    const triples = <List<int>>[
      [1, 2, 3], [2, 3, 4], [3, 4, 5], [4, 5, 6], [5, 6, 7],
      [6, 7, 8], [7, 8, 9], [8, 9, 10], [9, 10, 11],
      [10, 11, 12], [11, 12, 13], [12, 13, 1],
    ];
    for (final t in triples) {
      if (!t.contains(anchor.rank)) continue;
      final needed = t.where((r) => r != anchor.rank).toList();
      final c1 = sameSuit[needed[0]];
      final c2 = sameSuit[needed[1]];
      if (c1 != null && c2 != null) {
        addIfUnique(MeldType.pureSequence, [anchor, c1, c2]);
      }
    }

    // 2. Tunnel containing anchor (3 identical cards)
    final identicalOthers = pool
        .where((c) => !identical(c, anchor) && c.matchesIdentity(anchor))
        .toList();
    if (identicalOthers.length >= 2) {
      addIfUnique(
        MeldType.tunnel,
        [anchor, identicalOthers[0], identicalOthers[1]],
      );
    }

    // 3. Natural trials containing anchor (3 same rank, 3 distinct suits)
    final otherSuits = <QuantumSuit, QuantumCard>{};
    for (final c in pool) {
      if (c.rank == anchor.rank && c.suit != anchor.suit) {
        otherSuits.putIfAbsent(c.suit, () => c);
      }
    }
    final suitCards = otherSuits.values.toList();
    for (var i = 0; i < suitCards.length; i++) {
      for (var j = i + 1; j < suitCards.length; j++) {
        addIfUnique(MeldType.trial, [anchor, suitCards[i], suitCards[j]]);
      }
    }

    return results;
  }

  static HandEvaluation _evaluateWithStrategy(
    List<QuantumCard> hand, {
    required QuantumCard? tiplu,
    required bool hasSeenTiplu,
    required bool tunnelsAndTrialsFirst,
  }) {
    final remaining = List<QuantumCard>.from(hand);
    final melds = <MeldGroup>[];

    void extractPure() {
      while (true) {
        final seq = _extractBestPureSequence(remaining);
        if (seq == null) break;
        melds.add(MeldGroup(type: MeldType.pureSequence, cards: seq));
        for (final c in seq) {
          remaining.remove(c);
        }
      }
    }

    void extractTunnelsAndTrials() {
      while (true) {
        final tunnel = _extractTunnel(remaining);
        if (tunnel == null) break;
        melds.add(MeldGroup(type: MeldType.tunnel, cards: tunnel));
        for (final c in tunnel) {
          remaining.remove(c);
        }
      }
      while (true) {
        final trial = _extractNaturalTrial(remaining);
        if (trial == null) break;
        melds.add(MeldGroup(type: MeldType.trial, cards: trial));
        for (final c in trial) {
          remaining.remove(c);
        }
      }
    }

    if (tunnelsAndTrialsFirst) {
      extractTunnelsAndTrials();
      extractPure();
    } else {
      extractPure();
      extractTunnelsAndTrials();
    }

    // Step 4: If player has seen Tiplu, use wildcards to complete impure sequences & trials.
    final pureSeqCount =
        melds.where((m) => m.type == MeldType.pureSequence).length;
    if (hasSeenTiplu && pureSeqCount >= requiredPureSequences) {
      final wilds =
          remaining.where((c) => isWildCard(c, tiplu, hasSeenTiplu)).toList();
      final normals =
          remaining.where((c) => !isWildCard(c, tiplu, hasSeenTiplu)).toList();

      // Try completing near-sequences (2 same-suit cards within gap <= 2) with wilds.
      while (wilds.isNotEmpty) {
        final pairSeq = _extractNearSequence(normals);
        if (pairSeq == null) break;
        final wild = wilds.removeLast();
        for (final c in pairSeq) {
          normals.remove(c);
        }
        remaining
          ..clear()
          ..addAll(normals)
          ..addAll(wilds);
        melds.add(
          MeldGroup(
            type: MeldType.impureSequence,
            cards: [...pairSeq, wild],
          ),
        );
      }

      // Try completing near-trials (2 same rank, different suits) with wilds.
      while (wilds.isNotEmpty) {
        final pairTrial = _extractNearTrial(normals);
        if (pairTrial == null) break;
        final wild = wilds.removeLast();
        for (final c in pairTrial) {
          normals.remove(c);
        }
        remaining
          ..clear()
          ..addAll(normals)
          ..addAll(wilds);
        melds.add(
          MeldGroup(
            type: MeldType.trial,
            cards: [...pairTrial, wild],
          ),
        );
      }

      // If 3+ wilds remain, they form a wild trial.
      while (wilds.length >= 3) {
        final group = [
          wilds.removeLast(),
          wilds.removeLast(),
          wilds.removeLast(),
        ];
        remaining
          ..clear()
          ..addAll(normals)
          ..addAll(wilds);
        melds.add(MeldGroup(type: MeldType.trial, cards: group));
      }

      // Attach any leftover wilds onto existing completed melds if player otherwise finished.
      if (normals.isEmpty && wilds.isNotEmpty && melds.isNotEmpty) {
        final target = melds.first;
        final expanded = [...target.cards, ...wilds];
        melds[0] = MeldGroup(type: target.type, cards: expanded);
        wilds.clear();
        remaining.clear();
      }
    }

    // Step 5: Identify remaining dubles (pairs of identical cards) for visual guidance.
    final dubleCheck = List<QuantumCard>.from(remaining);
    var dubleCount = 0;
    while (true) {
      final pair = _extractDuble(dubleCheck);
      if (pair == null) break;
      dubleCount++;
      melds.add(MeldGroup(type: MeldType.duble, cards: pair));
      for (final c in pair) {
        dubleCheck.remove(c);
        remaining.remove(c);
      }
    }

    final pureCount =
        melds.where((m) => m.type == MeldType.pureSequence).length;
    final tunnelCount = melds.where((m) => m.type == MeldType.tunnel).length;
    final trialCount = melds.where((m) => m.type == MeldType.trial).length;
    final canLock = pureCount >= requiredPureSequences;

    // For a valid SHOW, hand must contain exactly 21 cards,
    // at least 3 pure sequences, and zero unmatched/duble leftover cards.
    final canShow = hasSeenTiplu &&
        canLock &&
        remaining.isEmpty &&
        dubleCount == 0 &&
        hand.length == cardsPerHand;

    return HandEvaluation(
      melds: melds,
      pureSequences: pureCount,
      tunnels: tunnelCount,
      trials: trialCount,
      dubles: dubleCount,
      unmatched: remaining,
      canLockOverride: canLock,
      canDeclareShow: canShow,
    );
  }

  /// Finds the shortest clean pure sequence of length 3 in [pool] so more
  /// sequences can be preserved (leaving extra cards to form another 3-card run
  /// or trial).
  static List<QuantumCard>? _extractBestPureSequence(List<QuantumCard> pool) {
    final bySuit = <QuantumSuit, List<QuantumCard>>{};
    for (final c in pool) {
      if (c.isWildJoker) continue;
      bySuit.putIfAbsent(c.suit, () => []).add(c);
    }

    for (final suit in QuantumSuit.values) {
      final list = bySuit[suit];
      if (list == null || list.length < 3) continue;

      final byRank = <int, QuantumCard>{};
      for (final c in list) {
        byRank.putIfAbsent(c.rank, () => c);
      }

      // Check standard runs A-2-3 .. J-Q-K
      for (var start = 1; start <= 11; start++) {
        if (byRank.containsKey(start) &&
            byRank.containsKey(start + 1) &&
            byRank.containsKey(start + 2)) {
          return [byRank[start]!, byRank[start + 1]!, byRank[start + 2]!];
        }
      }

      // Check Q-K-A run
      if (byRank.containsKey(12) &&
          byRank.containsKey(13) &&
          byRank.containsKey(1)) {
        return [byRank[12]!, byRank[13]!, byRank[1]!];
      }
    }
    return null;
  }

  static List<QuantumCard>? _extractTunnel(List<QuantumCard> pool) {
    final grouped = <String, List<QuantumCard>>{};
    for (final c in pool) {
      if (c.isWildJoker) continue;
      grouped.putIfAbsent(c.identityKey, () => []).add(c);
    }
    for (final list in grouped.values) {
      if (list.length >= 3) {
        return list.take(3).toList();
      }
    }
    return null;
  }

  static List<QuantumCard>? _extractNaturalTrial(List<QuantumCard> pool) {
    final byRank = <int, Map<QuantumSuit, QuantumCard>>{};
    for (final c in pool) {
      if (c.isWildJoker) continue;
      final map = byRank.putIfAbsent(c.rank, () => {});
      map.putIfAbsent(c.suit, () => c);
    }
    for (final map in byRank.values) {
      if (map.length >= 3) {
        return map.values.take(3).toList();
      }
    }
    return null;
  }

  static List<QuantumCard>? _extractNearSequence(List<QuantumCard> pool) {
    final bySuit = <QuantumSuit, List<QuantumCard>>{};
    for (final c in pool) {
      bySuit.putIfAbsent(c.suit, () => []).add(c);
    }
    for (final suit in QuantumSuit.values) {
      final list = bySuit[suit];
      if (list == null || list.length < 2) continue;
      list.sort((a, b) => a.rank.compareTo(b.rank));
      for (var i = 0; i < list.length - 1; i++) {
        final diff = list[i + 1].rank - list[i].rank;
        if (diff == 1 || diff == 2) {
          return [list[i], list[i + 1]];
        }
      }
      // Check A with Q or K
      final ace = list.where((c) => c.rank == 1).firstOrNull;
      final high = list.where((c) => c.rank == 12 || c.rank == 13).firstOrNull;
      if (ace != null && high != null) {
        return [high, ace];
      }
    }
    return null;
  }

  static List<QuantumCard>? _extractNearTrial(List<QuantumCard> pool) {
    final byRank = <int, Map<QuantumSuit, QuantumCard>>{};
    for (final c in pool) {
      final map = byRank.putIfAbsent(c.rank, () => {});
      map.putIfAbsent(c.suit, () => c);
    }
    for (final map in byRank.values) {
      if (map.length >= 2) {
        return map.values.take(2).toList();
      }
    }
    return null;
  }

  static List<QuantumCard>? _extractDuble(List<QuantumCard> pool) {
    final grouped = <String, List<QuantumCard>>{};
    for (final c in pool) {
      if (c.isWildJoker) continue;
      grouped.putIfAbsent(c.identityKey, () => []).add(c);
    }
    for (final list in grouped.values) {
      if (list.length >= 2) {
        return list.take(2).toList();
      }
    }
    return null;
  }

  /// Auto-sorts a hand cleanly by Suit, Sequence (melds grouped first), or Value.
  static List<QuantumCard> sortHand(
    List<QuantumCard> hand,
    SortMode mode, {
    QuantumCard? tiplu,
    bool hasSeenTiplu = false,
  }) {
    final copy = List<QuantumCard>.from(hand);
    switch (mode) {
      case SortMode.suit:
        copy.sort((a, b) {
          if (a.isWildJoker != b.isWildJoker) return a.isWildJoker ? 1 : -1;
          final s = a.suit.index.compareTo(b.suit.index);
          if (s != 0) return s;
          return a.rank.compareTo(b.rank);
        });
        return copy;
      case SortMode.value:
        copy.sort((a, b) {
          final r = b.valueSortRank.compareTo(a.valueSortRank);
          if (r != 0) return r;
          return a.suit.index.compareTo(b.suit.index);
        });
        return copy;
      case SortMode.sequence:
        final eval = evaluateHand(
          copy,
          tiplu: tiplu,
          hasSeenTiplu: hasSeenTiplu,
        );
        final ordered = <QuantumCard>[];
        for (final group in eval.melds) {
          final sortedGroup = List<QuantumCard>.from(group.cards)
            ..sort((a, b) {
              if (a.isWildJoker != b.isWildJoker) {
                return a.isWildJoker ? 1 : -1;
              }
              final r = a.rank.compareTo(b.rank);
              if (r != 0) return r;
              return a.suit.index.compareTo(b.suit.index);
            });
          ordered.addAll(sortedGroup);
        }
        final rest = List<QuantumCard>.from(eval.unmatched)
          ..sort((a, b) {
            if (a.isWildJoker != b.isWildJoker) return a.isWildJoker ? 1 : -1;
            final s = a.suit.index.compareTo(b.suit.index);
            if (s != 0) return s;
            return a.rank.compareTo(b.rank);
          });
        ordered.addAll(rest);
        return ordered;
    }
  }

  /// Calculates zero-sum round settlement across all players when [winnerIndex]
  /// declares SHOW (or round terminates with top score).
  static List<RoundScoreEntry> settleRound({
    required List<PlayerState> players,
    required int winnerIndex,
    required QuantumCard? tiplu,
  }) {
    final n = players.length;
    final maals = List<MaalBreakdown>.generate(
      n,
      (i) => calculateMaal(
        players[i].hand,
        tiplu,
        hasSeenTiplu: players[i].hasSeenTiplu || i == winnerIndex,
      ),
    );

    final gameDeltas = List<int>.filled(n, 0);
    final maalDeltas = List<int>.filled(n, 0);

    // Base game penalty: Seen losers pay 3, Unseen losers pay 10 to winner.
    for (var i = 0; i < n; i++) {
      if (i == winnerIndex) continue;
      final penalty =
          players[i].hasSeenTiplu ? seenGamePenalty : unseenGamePenalty;
      gameDeltas[i] -= penalty;
      gameDeltas[winnerIndex] += penalty;
    }

    // Zero-sum Maal settlement: every player pays/collects pairwise based on Maal.
    // Unseen players count 0 Maal.
    for (var i = 0; i < n; i++) {
      for (var j = i + 1; j < n; j++) {
        final diff = maals[i].total - maals[j].total;
        maalDeltas[i] += diff;
        maalDeltas[j] -= diff;
      }
    }

    final entries = <RoundScoreEntry>[];
    for (var i = 0; i < n; i++) {
      final delta = gameDeltas[i] + maalDeltas[i];
      players[i].totalScore += delta;
      entries.add(
        RoundScoreEntry(
          playerId: players[i].id,
          name: players[i].name,
          callsign: players[i].callsign,
          isWinner: i == winnerIndex,
          hasSeenTiplu: players[i].hasSeenTiplu || i == winnerIndex,
          maal: maals[i],
          gameDelta: gameDeltas[i],
          maalDelta: maalDeltas[i],
          roundDelta: delta,
          newTotal: players[i].totalScore,
        ),
      );
    }
    return entries;
  }

  /// Helper to find a card's Maal role badge only if the player has seen Tiplu.
  static bool isCardInPureMeld(QuantumCard card, HandEvaluation? eval) {
    if (eval == null) return false;
    for (final m in eval.melds) {
      if (m.type.isPureMeld && m.cards.contains(card)) return true;
    }
    return false;
  }
}

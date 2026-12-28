import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:quantum_deck_app/engine/marriage_rules.dart';
import 'package:quantum_deck_app/models/card_model.dart';
import 'package:quantum_deck_app/models/player_model.dart';

void main() {
  group('MarriageRules core engine', () {
    test('builds 3-deck shoe with 156 standard cards + 6 wilds', () {
      final shoe = MarriageRules.buildShoe(rng: Random(42));
      expect(shoe.length, 162);
      expect(shoe.where((c) => c.isWildJoker).length, 6);
      expect(shoe.where((c) => !c.isWildJoker).length, 156);
    });

    test('computes Tiplu, Poplu, Jhiplu, Alter, and Wild roles accurately', () {
      const tiplu = QuantumCard(
        id: 'tip',
        deckIndex: 0,
        suit: QuantumSuit.plasma,
        rank: 1, // Ace of Plasma (Hearts)
      );
      const poplu = QuantumCard(
        id: 'pop',
        deckIndex: 0,
        suit: QuantumSuit.plasma,
        rank: 2,
      );
      const jhiplu = QuantumCard(
        id: 'jhip',
        deckIndex: 0,
        suit: QuantumSuit.plasma,
        rank: 13, // K wraps below A
      );
      const alter = QuantumCard(
        id: 'alt',
        deckIndex: 0,
        suit: QuantumSuit.solar, // Paired warm suit
        rank: 1,
      );
      const wild = QuantumCard(
        id: 'w',
        deckIndex: 0,
        suit: QuantumSuit.cryo,
        rank: 0,
        isWildJoker: true,
      );
      const plain = QuantumCard(
        id: 'p',
        deckIndex: 0,
        suit: QuantumSuit.voidSuit,
        rank: 7,
      );

      expect(MarriageRules.maalRoleOf(tiplu, tiplu), MaalRole.tiplu);
      expect(MarriageRules.maalRoleOf(poplu, tiplu), MaalRole.poplu);
      expect(MarriageRules.maalRoleOf(jhiplu, tiplu), MaalRole.jhiplu);
      expect(MarriageRules.maalRoleOf(alter, tiplu), MaalRole.alter);
      expect(MarriageRules.maalRoleOf(wild, tiplu), MaalRole.man);
      expect(MarriageRules.maalRoleOf(plain, tiplu), MaalRole.none);

      // Marriage combo: Tiplu (3) + Poplu (2) + Jhiplu (2) + Alter (5) + Wild (2) + Marriage (10) = 24
      final maal = MarriageRules.calculateMaal(
        [tiplu, poplu, jhiplu, alter, wild, plain],
        tiplu,
        hasSeenTiplu: true,
      );
      expect(maal.hasMarriage, isTrue);
      expect(maal.total, 24);

      // Unseen player always scores 0 Maal.
      final unseenMaal = MarriageRules.calculateMaal(
        [tiplu, poplu, jhiplu],
        tiplu,
        hasSeenTiplu: false,
      );
      expect(unseenMaal.total, 0);
    });

    test('detects 3 pure sequences override gate and valid 21-card SHOW', () {
      const hand = <QuantumCard>[
        // Pure Seq 1: Plasma 2-3-4
        QuantumCard(id: '1', deckIndex: 0, suit: QuantumSuit.plasma, rank: 2),
        QuantumCard(id: '2', deckIndex: 0, suit: QuantumSuit.plasma, rank: 3),
        QuantumCard(id: '3', deckIndex: 0, suit: QuantumSuit.plasma, rank: 4),
        // Pure Seq 2: Solar 5-6-7
        QuantumCard(id: '4', deckIndex: 0, suit: QuantumSuit.solar, rank: 5),
        QuantumCard(id: '5', deckIndex: 0, suit: QuantumSuit.solar, rank: 6),
        QuantumCard(id: '6', deckIndex: 0, suit: QuantumSuit.solar, rank: 7),
        // Pure Seq 3: Void Q-K-A
        QuantumCard(id: '7', deckIndex: 0, suit: QuantumSuit.voidSuit, rank: 12),
        QuantumCard(id: '8', deckIndex: 0, suit: QuantumSuit.voidSuit, rank: 13),
        QuantumCard(id: '9', deckIndex: 0, suit: QuantumSuit.voidSuit, rank: 1),
        // Pure Seq 4: Cryo 8-9-10
        QuantumCard(id: '10', deckIndex: 0, suit: QuantumSuit.cryo, rank: 8),
        QuantumCard(id: '11', deckIndex: 0, suit: QuantumSuit.cryo, rank: 9),
        QuantumCard(id: '12', deckIndex: 0, suit: QuantumSuit.cryo, rank: 10),
        // Tunnel: three Plasma 9s
        QuantumCard(id: '13', deckIndex: 0, suit: QuantumSuit.plasma, rank: 9),
        QuantumCard(id: '14', deckIndex: 1, suit: QuantumSuit.plasma, rank: 9),
        QuantumCard(id: '15', deckIndex: 2, suit: QuantumSuit.plasma, rank: 9),
        // Trial: three 4s (Solar, Void, Cryo)
        QuantumCard(id: '16', deckIndex: 0, suit: QuantumSuit.solar, rank: 4),
        QuantumCard(id: '17', deckIndex: 0, suit: QuantumSuit.voidSuit, rank: 4),
        QuantumCard(id: '18', deckIndex: 0, suit: QuantumSuit.cryo, rank: 4),
        // Trial: three Js
        QuantumCard(id: '19', deckIndex: 0, suit: QuantumSuit.plasma, rank: 11),
        QuantumCard(id: '20', deckIndex: 0, suit: QuantumSuit.solar, rank: 11),
        QuantumCard(id: '21', deckIndex: 0, suit: QuantumSuit.cryo, rank: 11),
      ];

      final evalLocked = MarriageRules.evaluateHand(hand, hasSeenTiplu: false);
      expect(evalLocked.canLockOverride, isTrue);
      expect(evalLocked.pureSequences, greaterThanOrEqualTo(3));
      expect(evalLocked.canDeclareShow, isFalse); // Must reveal Tiplu first!

      final evalSeen = MarriageRules.evaluateHand(hand, hasSeenTiplu: true);
      expect(evalSeen.canDeclareShow, isTrue);
      expect(evalSeen.unmatched, isEmpty);
    });

    test('round settlement is strictly zero-sum', () {
      const tiplu = QuantumCard(
        id: 't',
        deckIndex: 0,
        suit: QuantumSuit.cryo,
        rank: 5,
      );
      final players = [
        PlayerState(
          id: 'p1',
          name: 'Winner',
          callsign: 'P1',
          isHuman: true,
          hasSeenTiplu: true,
          hand: const [
            QuantumCard(id: 'a', deckIndex: 0, suit: QuantumSuit.cryo, rank: 5),
            QuantumCard(id: 'b', deckIndex: 0, suit: QuantumSuit.cryo, rank: 6),
          ],
        ),
        PlayerState(
          id: 'p2',
          name: 'SeenBot',
          callsign: 'P2',
          isHuman: false,
          hasSeenTiplu: true,
          hand: const [
            QuantumCard(
              id: 'c',
              deckIndex: 0,
              suit: QuantumSuit.voidSuit,
              rank: 5, // Alter = 5 pts
            ),
          ],
        ),
        PlayerState(
          id: 'p3',
          name: 'UnseenBot',
          callsign: 'P3',
          isHuman: false,
          hasSeenTiplu: false,
          hand: const [
            QuantumCard(id: 'd', deckIndex: 0, suit: QuantumSuit.cryo, rank: 5),
          ],
        ),
      ];

      final entries = MarriageRules.settleRound(
        players: players,
        winnerIndex: 0,
        tiplu: tiplu,
      );
      final sum = entries.fold<int>(0, (acc, e) => acc + e.roundDelta);
      expect(sum, 0);
      expect(entries[0].gameDelta, 13); // 3 from SeenBot + 10 from UnseenBot
      expect(entries[2].maal.total, 0); // Unseen counts 0 Maal
    });
  });
}

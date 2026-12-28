import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../engine/marriage_rules.dart';
import '../models/card_model.dart';
import '../models/meld_model.dart';
import 'quantum_card_widget.dart';

/// Curved fan-out touch hand supporting 21+ cards with drag-and-drop
/// reordering, tap-to-lift selection, group splits, and pure-meld highlights.
class FanHandWidget extends StatelessWidget {
  const FanHandWidget({
    super.key,
    required this.cards,
    required this.selectedCardId,
    required this.tiplu,
    required this.hasSeenTiplu,
    required this.evaluation,
    required this.groupSplits,
    required this.onSelectCard,
    required this.onReorderCard,
  });

  final List<QuantumCard> cards;
  final String? selectedCardId;
  final QuantumCard? tiplu;
  final bool hasSeenTiplu;
  final HandEvaluation? evaluation;
  final Set<int> groupSplits;
  final ValueChanged<String> onSelectCard;
  final void Function(int fromIndex, int toIndex) onReorderCard;

  @override
  Widget build(BuildContext context) {
    if (cards.isEmpty) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableW = constraints.maxWidth - 20;
        final cardH = (constraints.maxHeight - 24).clamp(74.0, 108.0);
        final cardW = cardH * 0.69;

        // Calculate overlap stride so all 21-22 cards fit cleanly in landscape.
        final count = cards.length;
        final splitCount = groupSplits.length.clamp(0, 6);
        final splitGap = 10.0;
        final rawStep = count <= 1
            ? cardW
            : (availableW - cardW - splitCount * splitGap) / (count - 1);
        final step = rawStep.clamp(22.0, cardW * 0.86);

        final totalW =
            cardW + (count - 1) * step + splitCount * splitGap;
        final startX = math.max(8.0, (constraints.maxWidth - totalW) / 2);

        final children = <Widget>[];
        var cursorX = startX;
        final mid = (count - 1) / 2.0;

        for (var i = 0; i < count; i++) {
          final card = cards[i];
          final norm = count <= 1 ? 0.0 : (i - mid) / math.max(1.0, mid);
          final isSelected = card.id == selectedCardId;
          final arcY = norm * norm * 11.0;
          final angle = norm * 0.14;
          final topOffset = (constraints.maxHeight - cardH) -
              (isSelected ? 18.0 : 4.0) +
              arcY;
          final leftOffset = cursorX;
          final role = hasSeenTiplu
              ? MarriageRules.maalRoleOf(card, tiplu)
              : MaalRole.none;
          final inPure = MarriageRules.isCardInPureMeld(card, evaluation);

          children.add(
            Positioned(
              key: ValueKey('slot_${card.id}'),
              left: leftOffset,
              top: topOffset.clamp(0.0, constraints.maxHeight - cardH + 6),
              child: DragTarget<int>(
                onWillAcceptWithDetails: (details) => details.data != i,
                onAcceptWithDetails: (details) =>
                    onReorderCard(details.data, i),
                builder: (context, candidates, _) {
                  final hovered = candidates.isNotEmpty;
                  return LongPressDraggable<int>(
                    data: i,
                    delay: const Duration(milliseconds: 110),
                    feedback: Transform.scale(
                      scale: 1.08,
                      child: Material(
                        color: Colors.transparent,
                        child: QuantumCardWidget(
                          card: card,
                          width: cardW,
                          height: cardH,
                          selected: true,
                          maalRole: role,
                          inPureMeld: inPure,
                        ),
                      ),
                    ),
                    childWhenDragging: Opacity(
                      opacity: 0.25,
                      child: Transform.rotate(
                        angle: angle,
                        child: QuantumCardWidget(
                          card: card,
                          width: cardW,
                          height: cardH,
                        ),
                      ),
                    ),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 120),
                      transform: Matrix4.identity()
                        ..translateByDouble(hovered ? 4.0 : 0.0, 0.0, 0.0, 1.0),
                      child: Transform.rotate(
                        angle: isSelected ? 0.0 : angle,
                        alignment: Alignment.bottomCenter,
                        child: QuantumCardWidget(
                          card: card,
                          width: cardW,
                          height: cardH,
                          selected: isSelected || hovered,
                          maalRole: role,
                          inPureMeld: inPure,
                          onTap: () => onSelectCard(card.id),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          );

          cursorX += step;
          if (groupSplits.contains(i)) {
            cursorX += splitGap;
          }
        }

        return SizedBox(
          width: constraints.maxWidth,
          height: constraints.maxHeight,
          child: Stack(
            clipBehavior: Clip.none,
            children: children,
          ),
        );
      },
    );
  }
}

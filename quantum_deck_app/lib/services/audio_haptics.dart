import 'package:flutter/services.dart';

/// Zero-dependency audio & haptic feedback service for tactile 60fps card play.
class AudioHapticsService {
  bool soundEnabled = true;
  bool hapticsEnabled = true;

  void sync({required bool sound, required bool haptics}) {
    soundEnabled = sound;
    hapticsEnabled = haptics;
  }

  void cardTap() {
    if (hapticsEnabled) HapticFeedback.selectionClick();
    if (soundEnabled) SystemSound.play(SystemSoundType.click);
  }

  void cardDraw() {
    if (hapticsEnabled) HapticFeedback.lightImpact();
    if (soundEnabled) SystemSound.play(SystemSoundType.click);
  }

  void cardDiscard() {
    if (hapticsEnabled) HapticFeedback.mediumImpact();
    if (soundEnabled) SystemSound.play(SystemSoundType.click);
  }

  void sortSnap() {
    if (hapticsEnabled) HapticFeedback.selectionClick();
  }

  void systemOverride() {
    if (hapticsEnabled) HapticFeedback.heavyImpact();
    if (soundEnabled) SystemSound.play(SystemSoundType.alert);
  }

  void showVictory() {
    if (hapticsEnabled) HapticFeedback.heavyImpact();
    if (soundEnabled) SystemSound.play(SystemSoundType.alert);
  }
}

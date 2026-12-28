import 'package:material_ui/material_ui.dart';

/// Ultra-futuristic dark obsidian sci-fi command deck palette and theme tokens
/// aligned with DTD Gaming's obsidian/cyan identity.
class QuantumColors {
  QuantumColors._();

  static const Color obsidianBg = Color(0xFF030712);
  static const Color deckSurface = Color(0xFF071121);
  static const Color panelGlass = Color(0xB80A1931);
  static const Color panelBorder = Color(0x4768DCFF);
  static const Color cyanGlow = Color(0xFF5CE6FF);
  static const Color cyanBright = Color(0xFF9DF2FF);
  static const Color steelLight = Color(0xFF3A4A64);
  static const Color steelDark = Color(0xFF101929);
  static const Color titaniumRim = Color(0xFF6B81A1);

  // Suit palette (Plasma=Hearts, Solar=Diamonds, Void=Spades, Cryo=Clubs)
  static const Color plasma = Color(0xFFFF4F79);
  static const Color solar = Color(0xFFFFBD3F);
  static const Color voidSuit = Color(0xFFC5D5F0);
  static const Color cryo = Color(0xFF38D4FF);
  static const Color wild = Color(0xFF5FFFB3);

  // Status & highlights
  static const Color amberAlert = Color(0xFFFFC145);
  static const Color overrideGreen = Color(0xFF47F0B2);
  static const Color danger = Color(0xFFFF5E74);
  static const Color textPrimary = Color(0xFFEAF7FF);
  static const Color textSecondary = Color(0xFF98B0CE);
  static const Color textMuted = Color(0xFF5D7696);
}

class QuantumTheme {
  QuantumTheme._();

  static ThemeData buildTheme() {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: QuantumColors.obsidianBg,
      colorScheme: const ColorScheme.dark(
        primary: QuantumColors.cyanGlow,
        secondary: QuantumColors.overrideGreen,
        surface: QuantumColors.deckSurface,
        error: QuantumColors.danger,
        onPrimary: Color(0xFF02101D),
        onSecondary: Color(0xFF021811),
        onSurface: QuantumColors.textPrimary,
      ),
      textTheme: base.textTheme.apply(
        bodyColor: QuantumColors.textPrimary,
        displayColor: QuantumColors.textPrimary,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: const Color(0xF0071427),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: QuantumColors.panelBorder, width: 1.2),
        ),
      ),
    );
  }

  static BoxDecoration glassPanel({
    double radius = 14,
    Color? borderColor,
    Color? tint,
    double borderWidth = 1.0,
  }) {
    return BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          tint ?? const Color(0xCC0C203D),
          const Color(0xC2050D1C),
        ],
      ),
      border: Border.all(
        color: borderColor ?? QuantumColors.panelBorder,
        width: borderWidth,
      ),
      boxShadow: const [
        BoxShadow(
          color: Color(0x88000000),
          blurRadius: 20,
          offset: Offset(0, 8),
        ),
      ],
    );
  }
}

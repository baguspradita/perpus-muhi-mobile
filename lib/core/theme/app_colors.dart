import 'package:flutter/material.dart';

abstract class AppColors {
  // ==================== DESIGN SYSTEM COLORS ====================

  // Primary - Soft Academic Navy (trust, knowledge, academia)
  static const Color primary = Color(0xFF1E3A5F);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color primaryContainer = Color(0xFFDBEAFE);
  static const Color onPrimaryContainer = Color(0xFF0F172A);
  static const Color inversePrimary = Color(0xFF94A3B8);

  // Accent - Calm Teal (highlights, focus, interactive links)
  static const Color accent = Color(0xFF0F766E);
  // Luminous mint-teal for dark #1E3A5F / #0F172A surfaces (7.78:1 / 12.07:1)
  static const Color accentLight = Color(0xFF5EEAD4);
  static const Color luminousAccent = accentLight;
  // 5.47:1 on white, 5.23:1 on #F8FAFC
  static const Color accentText = Color(0xFF0F766E);
  static const Color onAccent = Color(0xFFFFFFFF);
  static const Color accentContainer = Color(0xFFCCFBF1);
  static const Color onAccentContainer = Color(0xFF134E4A);

  // Semantic Colors (status only, not for general UI) - WCAG AA >= 4.5:1
  static const Color success = Color(0xFF047857);
  static const Color onSuccess = Color(0xFFFFFFFF);
  static const Color successContainer = Color(0xFFD1FAE5);
  static const Color onSuccessContainer = Color(0xFF064E3B);

  static const Color warning = Color(0xFFB45309);
  static const Color onWarning = Color(0xFFFFFFFF);
  static const Color warningContainer = Color(0xFFFFF3C7);
  static const Color onWarningContainer = Color(0xFF78350F);

  // 6.47:1 with white text, 5.91:1 on dangerContainer (#FEF2F2)
  static const Color danger = Color(0xFFB91C1C);
  static const Color dangerText = danger;
  static const Color onDanger = Color(0xFFFFFFFF);
  static const Color dangerContainer = Color(0xFFFEF2F2);
  static const Color onDangerContainer = Color(0xFF991B1B);

  static const Color info = Color(0xFF2563EB);
  static const Color onInfo = Color(0xFFFFFFFF);
  static const Color infoContainer = Color(0xFFDBEAFE);
  static const Color onInfoContainer = Color(0xFF1E3A8A);

  // Surface Scale (Material 3 Surface Tokens) - Crisp Academic Slate
  static const Color surface = Color(0xFFF8FAFC);
  static const Color surfaceDim = Color(0xFFE2E8F0);
  static const Color surfaceBright = Color(0xFFF8FAFC);
  static const Color surfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color surfaceContainerLow = Color(0xFFF1F5F9);
  static const Color surfaceContainer = Color(0xFFE2E8F0);
  static const Color surfaceContainerHigh = Color(0xFFCBD5E1);
  static const Color surfaceContainerHighest = Color(0xFF94A3B8);

  // On Surface
  static const Color onSurface = Color(0xFF0F172A);
  static const Color onSurfaceVariant = Color(0xFF475569);

  // Inverse Surface
  static const Color inverseSurface = Color(0xFF0F172A);
  static const Color inverseOnSurface = Color(0xFFF8FAFC);

  // Outline
  static const Color outline = Color(0xFF94A3B8);
  static const Color outlineVariant = Color(0xFFE2E8F0);
  static const Color inputBorder = Color(0xFFCBD5E1);

  // Background
  static const Color background = Color(0xFFF8FAFC);
  static const Color onBackground = Color(0xFF0F172A);
  static const Color surfaceVariant = Color(0xFFE2E8F0);

  // Fixed Variants
  static const Color primaryFixed = Color(0xFFDBEAFE);
  static const Color primaryFixedDim = Color(0xFF94A3B8);
  static const Color onPrimaryFixed = Color(0xFF0F172A);
  static const Color onPrimaryFixedVariant = Color(0xFF1E3A5F);

  static const Color accentFixed = Color(0xFFCCFBF1);
  static const Color accentFixedDim = Color(0xFF5EEAD4);
  static const Color onAccentFixed = Color(0xFF134E4A);
  static const Color onAccentFixedVariant = accentText;

  // Shadow (tinted navy, not black)
  static const Color shadowPrimary = Color(0x1A1E3A5F);
  static const Color shadowLight = Color(0x0D0F172A);

  // Focus Ring (Calm Teal, 5.47:1 on white)
  static const Color focusRing = Color(0xFF0F766E);

  // Status Colors (Semantic) - Legacy aliases
  static const Color successLight = Color(0xFFD1FAE5);
  static const Color warningLight = Color(0xFFFFF3C7);
  static const Color dangerLight = Color(0xFFFEF2F2);
  static const Color infoLight = Color(0xFFDBEAFE);

  // ==================== LEGACY ALIASES (for backward compatibility) ====================
  static const Color textPrimary = onSurface;
  static const Color textHeading = onSurface;
  static const Color textBody = onSurfaceVariant;
  static const Color textSecondary = onSurfaceVariant;
  static const Color textMuted = Color(0xFF64748B); // 4.76:1 on white, 4.55:1 on #F8FAFC

  // Old semantic color names (mapped to new danger/warning/success)
  static const Color error = danger;
  static const Color onError = onDanger;
  static const Color errorContainer = dangerContainer;
  static const Color onErrorContainer = onDangerContainer;
  static const Color secondary = accent;
  static const Color onSecondary = onAccent;
  static const Color secondaryContainer = accentContainer;
  static const Color onSecondaryContainer = onAccentContainer;
  static const Color tertiary = accent;
  static const Color onTertiary = onAccent;
  static const Color tertiaryContainer = accentContainer;
  static const Color onTertiaryContainer = onAccentContainer;

  static const Color primaryHover = primary;
  static const Color primaryLight = primaryContainer;
  static const Color primaryBorder = outlineVariant;
  static const Color secondaryLight = accentContainer;
  static const Color errorLight = dangerContainer;
  static const Color border = outlineVariant;
  static const Color borderLight = outlineVariant;
  static const Color divider = outlineVariant;

  static const Color starFilled = Color(0xFFD4A843);
  static const Color categoryBg = primaryContainer;
}
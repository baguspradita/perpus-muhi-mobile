import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_radius.dart';

/// Noise overlay widget for subtle texture on backgrounds
/// Adds organic feel to flat digital surfaces
class NoiseOverlay extends StatelessWidget {
  final double opacity;
  final Color? color;
  final Widget? child;

  const NoiseOverlay({
    super.key,
    this.opacity = 0.03,
    this.color,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        if (child != null) child!,
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: Image.asset(
                'assets/images/noise.png',
                fit: BoxFit.cover,
                repeat: ImageRepeat.repeat,
                opacity: AlwaysStoppedAnimation<double>(opacity),
                color: color ?? AppColors.onSurface,
                colorBlendMode: BlendMode.srcATop,
                errorBuilder: (context, error, stackTrace) =>
                    const SizedBox.shrink(),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Ambient radial gradients for hero sections
/// Adds depth and focus without heavy graphics
class AppGradients {
  // Hero radial gradient - subtle center glow (AppColors.primary #1E3A5F)
  static const LinearGradient heroRadial = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0x081E3A5F), // 3% Soft Academic Navy at top
      Color(0x001E3A5F), // transparent at bottom
    ],
    stops: [0.0, 0.6],
  );

  // Hero radial gradient - calm teal accent (AppColors.accent #0F766E / #5EEAD4)
  static const LinearGradient heroWarm = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0x0A0F766E), // 4% Calm Teal at top
      Color(0x005EEAD4), // transparent accentLight at bottom
    ],
    stops: [0.0, 0.5],
  );

  // Radial gradient for centered hero focus
  static RadialGradient heroCenterRadial({
    Color? primaryColor,
    Color? accentColor,
    double radius = 0.7,
  }) {
    return RadialGradient(
      radius: radius,
      colors: [
        (primaryColor ?? AppColors.primary).withValues(alpha: 0.04),
        (accentColor ?? AppColors.accent).withValues(alpha: 0.02),
        Colors.transparent,
      ],
      stops: const [0.0, 0.4, 1.0],
    );
  }

  // Subtle top-to-bottom fade for sections
  static const LinearGradient sectionFade = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Colors.transparent,
      Color(0x050F172A), // 2% dark at bottom
    ],
    stops: [0.0, 1.0],
  );

  // Card hover/press gradient (subtle AppColors.primary #1E3A5F tint)
  static const LinearGradient cardPress = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0x081E3A5F),
      Color(0x051E3A5F),
    ],
  );

  // Button primary gradient (AppColors.primary #1E3A5F)
  static const LinearGradient buttonPrimary = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      AppColors.primary,
      Color(0xFF162C49),
    ],
  );

  // Button accent gradient (AppColors.accent #0F766E -> #134E4A)
  static const LinearGradient buttonAccent = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      AppColors.accent,
      AppColors.onAccentContainer,
    ],
  );

  // Input focus glow
  static BoxDecoration inputFocusGlow = BoxDecoration(
    borderRadius: BorderRadius.circular(8),
    boxShadow: [
      BoxShadow(
        color: AppColors.focusRing.withValues(alpha: 0.2),
        blurRadius: 8,
        spreadRadius: -2,
      ),
    ],
  );

  // Elevated shadow tokens (tinted navy)
  static List<BoxShadow> get elevation1 => [
        BoxShadow(
          color: AppColors.shadowPrimary.withValues(alpha: 0.3),
          blurRadius: 4,
          offset: const Offset(0, 1),
        ),
      ];

  static List<BoxShadow> get elevation2 => [
        BoxShadow(
          color: AppColors.shadowPrimary.withValues(alpha: 0.25),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
        BoxShadow(
          color: AppColors.shadowPrimary.withValues(alpha: 0.15),
          blurRadius: 2,
          offset: const Offset(0, 1),
        ),
      ];

  static List<BoxShadow> get elevation3 => [
        BoxShadow(
          color: AppColors.shadowPrimary.withValues(alpha: 0.2),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
        BoxShadow(
          color: AppColors.shadowPrimary.withValues(alpha: 0.1),
          blurRadius: 4,
          offset: const Offset(0, 2),
        ),
      ];

  static List<BoxShadow> get elevation4 => [
        BoxShadow(
          color: AppColors.shadowPrimary.withValues(alpha: 0.15),
          blurRadius: 24,
          offset: const Offset(0, 8),
        ),
        BoxShadow(
          color: AppColors.shadowPrimary.withValues(alpha: 0.08),
          blurRadius: 8,
          offset: const Offset(0, 4),
        ),
      ];
}

/// Scaffold wrapper with noise overlay and optional ambient gradient
class ThemedScaffold extends StatelessWidget {
  final PreferredSizeWidget? appBar;
  final Widget? body;
  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;
  final Widget? drawer;
  final Widget? endDrawer;
  final Color? backgroundColor;
  final bool useNoiseOverlay;
  final Gradient? ambientGradient;

  const ThemedScaffold({
    super.key,
    this.appBar,
    this.body,
    this.floatingActionButton,
    this.bottomNavigationBar,
    this.drawer,
    this.endDrawer,
    this.backgroundColor,
    this.useNoiseOverlay = true,
    this.ambientGradient,
  });

  @override
  Widget build(BuildContext context) {
    final scaffoldBody = Stack(
      children: [
        // Base background
        Container(
          color: backgroundColor ?? AppColors.background,
        ),
        // Ambient gradient
        if (ambientGradient != null)
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(gradient: ambientGradient),
              ),
            ),
          ),
        // Actual body content
        if (body != null) body!,
      ],
    );

    return Scaffold(
      appBar: appBar,
      body: useNoiseOverlay
          ? NoiseOverlay(
              child: scaffoldBody,
            )
          : scaffoldBody,
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: bottomNavigationBar,
      drawer: drawer,
      endDrawer: endDrawer,
      backgroundColor: Colors.transparent, // Transparent to show our stack
    );
  }
}

/// Decorated container with elevation shadows
class ElevatedContainer extends StatelessWidget {
  final Widget child;
  final int elevation;
  final BorderRadius? borderRadius;
  final Color? backgroundColor;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final Color? borderColor;

  const ElevatedContainer({
    super.key,
    required this.child,
    this.elevation = 1,
    this.borderRadius,
    this.backgroundColor,
    this.padding,
    this.margin,
    this.onTap,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final shadows = switch (elevation) {
      1 => AppGradients.elevation1,
      2 => AppGradients.elevation2,
      3 => AppGradients.elevation3,
      4 => AppGradients.elevation4,
      _ => AppGradients.elevation1,
    };

    final container = Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor ?? AppColors.surfaceContainerLowest,
        borderRadius: borderRadius ?? AppRadius.card,
        boxShadow: shadows,
        border: borderColor != null
            ? Border.all(color: borderColor!)
            : null,
      ),
      child: child,
    );

    if (onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: borderRadius ?? AppRadius.card,
        child: container,
      );
    }

    return container;
  }
}
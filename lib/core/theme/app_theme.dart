import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Font families bundled with the app.
abstract final class AppFonts {
  static const String display = 'Cinzel';
  static const String body = 'Inter';
}

/// Text styles shared across screens.
abstract final class AppText {
  static const TextStyle eyebrow = TextStyle(
    fontFamily: AppFonts.body,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 3.5,
    color: AppColors.inkMuted,
  );

  static const TextStyle title = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 30,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.5,
    height: 1.15,
    color: AppColors.parchment,
  );

  static const TextStyle body = TextStyle(
    fontFamily: AppFonts.body,
    fontSize: 15,
    height: 1.45,
    color: AppColors.inkSoft,
  );

  static const TextStyle button = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    letterSpacing: 2,
  );
}

abstract final class AppTheme {
  static ThemeData get dark {
    final base = ThemeData(
      brightness: Brightness.dark,
      useMaterial3: true,
      fontFamily: AppFonts.body,
      scaffoldBackgroundColor: AppColors.dusk,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.gold,
        onPrimary: AppColors.night,
        secondary: AppColors.goldLight,
        surface: AppColors.night,
        onSurface: AppColors.ink,
      ),
      splashFactory: InkSparkle.splashFactory,
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: AppColors.ink,
        displayColor: AppColors.parchment,
      ),
    );
  }
}

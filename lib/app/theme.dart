import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../models/document_item.dart';

/// Exact color palette tokens from docs/DESIGN.md.
abstract final class DocVaultColors {
  static const Color primary = Color(0xFF0F766E);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color primarySoft = Color(0xFFCCFBF1);
  static const Color onPrimarySoft = Color(0xFF115E59);

  static const Color canvas = Color(0xFFF4F6F9);
  static const Color onCanvas = Color(0xFF1E293B);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color onSurface = Color(0xFF1E293B);
  static const Color surfaceMuted = Color(0xFFEEF2F6);
  static const Color onSurfaceMuted = Color(0xFF475569);
  static const Color outline = Color(0xFFE2E8F0);
  static const Color scrim = Color(0xFF0F172A);

  static const Color catVehicle = Color(0xFFE0F2FE);
  static const Color onCatVehicle = Color(0xFF0369A1);
  static const Color catInsurance = Color(0xFFDCFCE7);
  static const Color onCatInsurance = Color(0xFF15803D);
  static const Color catEducation = Color(0xFFEDE9FE);
  static const Color onCatEducation = Color(0xFF5B21B6);
  static const Color catId = Color(0xFFFEF3C7);
  static const Color onCatId = Color(0xFFB45309);

  static const Color valid = Color(0xFFDCFCE7);
  static const Color onValid = Color(0xFF166534);
  static const Color warning = Color(0xFFFEF3C7);
  static const Color onWarning = Color(0xFF92400E);
  static const Color expired = Color(0xFFFEE2E2);
  static const Color onExpired = Color(0xFF991B1B);
}

/// 4px base spacing scale and 48dp accessibility touch-target minimum.
abstract final class DocVaultSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double pageMargin = 16;
  static const double minTouchTarget = 48;
}

/// Material 3 corner radii tokens from docs/DESIGN.md.
abstract final class DocVaultRadii {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double full = 9999;
}

/// Soft Elevated UI diffused elevation shadows from docs/DESIGN.md.
abstract final class DocVaultShadows {
  static const List<BoxShadow> softShadow = [
    BoxShadow(
      color: Color(0x0D0F172A), // rgba(15, 23, 42, 0.05)
      blurRadius: 16,
      offset: Offset(0, 4),
    ),
  ];

  static const List<BoxShadow> softShadowFab = [
    BoxShadow(
      color: Color(0x3D0F766E), // rgba(15, 118, 110, 0.24)
      blurRadius: 24,
      offset: Offset(0, 8),
    ),
  ];

  static const List<BoxShadow> softShadowSheet = [
    BoxShadow(
      color: Color(0x1F0F172A), // rgba(15, 23, 42, 0.12)
      blurRadius: 32,
      offset: Offset(0, -8),
    ),
  ];
}

/// Motion durations and curves from docs/DESIGN.md.
abstract final class DocVaultMotion {
  static const Duration tactilePress = Duration(milliseconds: 100);
  static const Duration sheetEnter = Duration(milliseconds: 240);
  static const Duration sheetExit = Duration(milliseconds: 180);
  static const Curve sheetEnterCurve = Cubic(0.2, 0, 0, 1);
}

/// Plus Jakarta Sans typography scale matching docs/DESIGN.md.
abstract final class DocVaultTypography {
  static TextStyle _base({
    required double fontSize,
    required double lineHeight,
    required double letterSpacing,
    required FontWeight fontWeight,
    Color color = DocVaultColors.onSurface,
    bool tabular = false,
  }) {
    return GoogleFonts.plusJakartaSans(
      fontSize: fontSize,
      height: lineHeight / fontSize,
      letterSpacing: letterSpacing,
      fontWeight: fontWeight,
      color: color,
      fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
    );
  }

  static TextStyle displayLg({Color color = DocVaultColors.onSurface}) => _base(
        fontSize: 36,
        lineHeight: 42,
        letterSpacing: -0.5,
        fontWeight: FontWeight.w700,
        color: color,
      );

  static TextStyle displayLgMobile({Color color = DocVaultColors.onSurface}) =>
      _base(
        fontSize: 28,
        lineHeight: 34,
        letterSpacing: -0.4,
        fontWeight: FontWeight.w700,
        color: color,
      );

  static TextStyle headlineLg({Color color = DocVaultColors.onSurface}) => _base(
        fontSize: 24,
        lineHeight: 30,
        letterSpacing: -0.3,
        fontWeight: FontWeight.w700,
        color: color,
      );

  static TextStyle headlineMd({Color color = DocVaultColors.onSurface}) => _base(
        fontSize: 20,
        lineHeight: 26,
        letterSpacing: -0.2,
        fontWeight: FontWeight.w700,
        color: color,
      );

  static TextStyle titleLg({Color color = DocVaultColors.onSurface}) => _base(
        fontSize: 17,
        lineHeight: 24,
        letterSpacing: -0.1,
        fontWeight: FontWeight.w600,
        color: color,
      );

  static TextStyle titleMd({
    Color color = DocVaultColors.onSurface,
    bool tabular = false,
  }) =>
      _base(
        fontSize: 15,
        lineHeight: 20,
        letterSpacing: 0,
        fontWeight: FontWeight.w600,
        color: color,
        tabular: tabular,
      );

  static TextStyle bodyMd({
    Color color = DocVaultColors.onSurface,
    bool tabular = false,
  }) =>
      _base(
        fontSize: 14,
        lineHeight: 20,
        letterSpacing: 0,
        fontWeight: FontWeight.w500,
        color: color,
        tabular: tabular,
      );

  static TextStyle bodySm({
    Color color = DocVaultColors.onSurfaceMuted,
    bool tabular = false,
  }) =>
      _base(
        fontSize: 12,
        lineHeight: 16,
        letterSpacing: 0,
        fontWeight: FontWeight.w500,
        color: color,
        tabular: tabular,
      );

  static TextStyle labelLg({Color color = DocVaultColors.onPrimary}) => _base(
        fontSize: 15,
        lineHeight: 20,
        letterSpacing: 0,
        fontWeight: FontWeight.w600,
        color: color,
      );

  static TextStyle labelMd({
    Color color = DocVaultColors.onSurface,
    bool tabular = false,
  }) =>
      _base(
        fontSize: 13,
        lineHeight: 18,
        letterSpacing: 0.1,
        fontWeight: FontWeight.w600,
        color: color,
        tabular: tabular,
      );

  static TextStyle labelSm({Color color = DocVaultColors.onSurfaceMuted}) =>
      _base(
        fontSize: 12,
        lineHeight: 16,
        letterSpacing: 0.2,
        fontWeight: FontWeight.w600,
        color: color,
      );
}

/// Visual tokens for a document category pill and icon box.
class DocVaultCategoryStyle {
  const DocVaultCategoryStyle({
    required this.background,
    required this.foreground,
    required this.icon,
  });

  final Color background;
  final Color foreground;
  final IconData icon;

  static DocVaultCategoryStyle of(DocumentCategory category) {
    switch (category) {
      case DocumentCategory.vehicle:
        return const DocVaultCategoryStyle(
          background: DocVaultColors.catVehicle,
          foreground: DocVaultColors.onCatVehicle,
          icon: Icons.directions_car_outlined,
        );
      case DocumentCategory.insurance:
        return const DocVaultCategoryStyle(
          background: DocVaultColors.catInsurance,
          foreground: DocVaultColors.onCatInsurance,
          icon: Icons.shield_outlined,
        );
      case DocumentCategory.education:
        return const DocVaultCategoryStyle(
          background: DocVaultColors.catEducation,
          foreground: DocVaultColors.onCatEducation,
          icon: Icons.school_outlined,
        );
      case DocumentCategory.idsAndOther:
        return const DocVaultCategoryStyle(
          background: DocVaultColors.catId,
          foreground: DocVaultColors.onCatId,
          icon: Icons.badge_outlined,
        );
    }
  }
}

/// Visual tokens for semantic expiry status pills.
class DocVaultStatusStyle {
  const DocVaultStatusStyle({
    required this.background,
    required this.foreground,
  });

  final Color background;
  final Color foreground;

  static DocVaultStatusStyle? of(ExpiryStatus status) {
    switch (status) {
      case ExpiryStatus.valid:
        return const DocVaultStatusStyle(
          background: DocVaultColors.valid,
          foreground: DocVaultColors.onValid,
        );
      case ExpiryStatus.expiringSoon:
        return const DocVaultStatusStyle(
          background: DocVaultColors.warning,
          foreground: DocVaultColors.onWarning,
        );
      case ExpiryStatus.expired:
        return const DocVaultStatusStyle(
          background: DocVaultColors.expired,
          foreground: DocVaultColors.onExpired,
        );
      case ExpiryStatus.none:
        return null;
    }
  }
}

/// Material 3 ThemeData implementing DocVault Warm Material 3.
abstract final class DocVaultTheme {
  static ThemeData get lightTheme {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: DocVaultColors.primary,
      onPrimary: DocVaultColors.onPrimary,
      primaryContainer: DocVaultColors.primarySoft,
      onPrimaryContainer: DocVaultColors.onPrimarySoft,
      secondary: DocVaultColors.primary,
      onSecondary: DocVaultColors.onPrimary,
      secondaryContainer: DocVaultColors.surfaceMuted,
      onSecondaryContainer: DocVaultColors.onSurfaceMuted,
      error: DocVaultColors.onExpired,
      onError: DocVaultColors.onPrimary,
      errorContainer: DocVaultColors.expired,
      onErrorContainer: DocVaultColors.onExpired,
      surface: DocVaultColors.surface,
      onSurface: DocVaultColors.onSurface,
      onSurfaceVariant: DocVaultColors.onSurfaceMuted,
      outline: DocVaultColors.outline,
      scrim: DocVaultColors.scrim,
    );

    return ThemeData(
      colorScheme: colorScheme,
      scaffoldBackgroundColor: DocVaultColors.canvas,
      textTheme: TextTheme(
        displayLarge: DocVaultTypography.displayLg(),
        displayMedium: DocVaultTypography.displayLgMobile(),
        headlineLarge: DocVaultTypography.headlineLg(),
        headlineMedium: DocVaultTypography.headlineMd(),
        titleLarge: DocVaultTypography.titleLg(),
        titleMedium: DocVaultTypography.titleMd(),
        bodyLarge: DocVaultTypography.bodyMd(),
        bodyMedium: DocVaultTypography.bodyMd(),
        bodySmall: DocVaultTypography.bodySm(),
        labelLarge: DocVaultTypography.labelLg(color: DocVaultColors.onSurface),
        labelMedium: DocVaultTypography.labelMd(),
        labelSmall: DocVaultTypography.labelSm(),
      ),
      dividerTheme: const DividerThemeData(
        color: DocVaultColors.outline,
        thickness: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: DocVaultColors.onSurface,
        contentTextStyle:
            DocVaultTypography.labelMd(color: DocVaultColors.surface),
        behavior: SnackBarBehavior.floating,
        shape: const StadiumBorder(),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: DocVaultColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DocVaultRadii.lg),
          side: const BorderSide(color: DocVaultColors.outline),
        ),
        titleTextStyle: DocVaultTypography.headlineMd(),
        contentTextStyle:
            DocVaultTypography.bodyMd(color: DocVaultColors.onSurfaceMuted),
      ),
    );
  }
}

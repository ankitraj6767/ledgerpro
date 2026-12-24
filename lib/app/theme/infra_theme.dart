import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Navdream Infra premium design system colors and theme.
class InfraColors {
  const InfraColors._();

  static const navy = Color(0xFF03152E); // deep navy header
  static const navyMid = Color(0xFF0A2748);
  static const royalBlue = Color(0xFF1D74F5); // primary action
  static const gold = Color(0xFFD6A83A); // accent
  static const green = Color(0xFF138A4A); // success / received
  static const orange = Color(0xFFC47B0A); // warning
  static const red = Color(0xFFC62828); // danger
  static const background = Color(0xFFF4F6F9);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceMuted = Color(0xFFF8FAFC);
  static const elevated = Color(0xFFFFFFFF);
  static const textPrimary = Color(0xFF101828);
  static const textSecondary = Color(0xFF5B6573);
  static const textMuted = Color(0xFF7A8494);
  static const border = Color(0xFFE4E7EC);
  static const divider = Color(0xFFEEF1F5);
  static const disabled = Color(0xFF98A2B3);
  static const focus = Color(0xFF1D74F5);
  static const income = Color(0xFF138A4A);
  static const expense = Color(0xFFC62828);
  static const credit = Color(0xFF138A4A);
  static const debit = Color(0xFFC62828);
  static const outstanding = Color(0xFFC47B0A);
  static const info = Color(0xFF1D74F5);
  static const overlay = Color(0x9903152E);
  static const shimmerBase = Color(0xFFE6E9EF);
  static const shimmerHighlight = Color(0xFFF6F8FC);
}

class InfraSpacing {
  const InfraSpacing._();

  static const xxs = 4.0;
  static const xs = 8.0;
  static const sm = 12.0;
  static const md = 16.0;
  static const lg = 20.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const xxxl = 40.0;
  static const huge = 48.0;
  static const massive = 64.0;

  static const screen = EdgeInsets.all(md);
  static const screenWide = EdgeInsets.all(xl);
  static const card = EdgeInsets.all(md);
  static const listItem = EdgeInsets.symmetric(horizontal: md, vertical: sm);
}

class InfraRadius {
  const InfraRadius._();

  static const xs = 6.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 20.0;
  static const pill = 999.0;

  static final xsAll = BorderRadius.circular(xs);
  static final smAll = BorderRadius.circular(sm);
  static final mdAll = BorderRadius.circular(md);
  static final lgAll = BorderRadius.circular(lg);
  static final xlAll = BorderRadius.circular(xl);
  static final pillAll = BorderRadius.circular(pill);
}

class InfraMotion {
  const InfraMotion._();

  static const instant = Duration(milliseconds: 120);
  static const standard = Duration(milliseconds: 200);
  static const emphasized = Duration(milliseconds: 280);
  static const curve = Curves.easeOutCubic;
}

class InfraShadows {
  const InfraShadows._();

  static List<BoxShadow> get card => [
    BoxShadow(
      color: InfraColors.navy.withValues(alpha: 0.04),
      blurRadius: 16,
      offset: const Offset(0, 6),
    ),
  ];

  static List<BoxShadow> get raised => [
    BoxShadow(
      color: InfraColors.navy.withValues(alpha: 0.08),
      blurRadius: 24,
      offset: const Offset(0, 10),
    ),
  ];
}

class InfraType {
  const InfraType._();

  static const tabular = [FontFeature.tabularFigures()];

  static const display = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: -0.6,
    color: InfraColors.textPrimary,
  );

  static const screenTitle = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.3,
    color: Colors.white,
  );

  static const section = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w700,
    height: 1.3,
    letterSpacing: -0.1,
    color: InfraColors.textPrimary,
  );

  static const cardTitle = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w700,
    height: 1.3,
    color: InfraColors.textPrimary,
  );

  static const amount = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    height: 1.2,
    fontFeatures: tabular,
    color: InfraColors.textPrimary,
  );

  static const balance = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 1.15,
    letterSpacing: -0.4,
    fontFeatures: tabular,
    color: InfraColors.textPrimary,
  );

  static const body = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.45,
    color: InfraColors.textPrimary,
  );

  static const supporting = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.45,
    color: InfraColors.textSecondary,
  );

  static const label = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 1.3,
    color: InfraColors.textPrimary,
  );

  static const caption = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.35,
    color: InfraColors.textSecondary,
  );

  static const metadata = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w500,
    height: 1.3,
    color: InfraColors.textMuted,
  );

  static const button = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: 0.1,
  );

  static const nav = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    height: 1.2,
  );
}

class InfraTheme {
  const InfraTheme._();

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: InfraColors.royalBlue,
      brightness: Brightness.light,
      primary: InfraColors.royalBlue,
      onPrimary: Colors.white,
      secondary: InfraColors.gold,
      onSecondary: InfraColors.navy,
      surface: InfraColors.surface,
      onSurface: InfraColors.textPrimary,
      error: InfraColors.red,
      onError: Colors.white,
      outline: InfraColors.border,
      outlineVariant: InfraColors.divider,
    );

    const textTheme = TextTheme(
      displayLarge: InfraType.display,
      displayMedium: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        height: 1.2,
        letterSpacing: -0.4,
        color: InfraColors.textPrimary,
      ),
      headlineSmall: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        height: 1.25,
        letterSpacing: -0.3,
        color: InfraColors.textPrimary,
      ),
      titleLarge: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        height: 1.3,
        letterSpacing: -0.2,
        color: InfraColors.textPrimary,
      ),
      titleMedium: InfraType.section,
      titleSmall: InfraType.cardTitle,
      bodyLarge: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: InfraColors.textPrimary,
      ),
      bodyMedium: InfraType.body,
      bodySmall: InfraType.supporting,
      labelLarge: InfraType.button,
      labelMedium: InfraType.label,
      labelSmall: InfraType.caption,
    );

    final outline = OutlineInputBorder(
      borderRadius: InfraRadius.mdAll,
      borderSide: const BorderSide(color: InfraColors.border),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: InfraColors.background,
      canvasColor: InfraColors.surface,
      fontFamily: 'Roboto',
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      visualDensity: VisualDensity.standard,
      splashFactory: InkRipple.splashFactory,
      dividerColor: InfraColors.divider,
      disabledColor: InfraColors.disabled,
      focusColor: InfraColors.royalBlue.withValues(alpha: 0.12),
      hoverColor: InfraColors.navy.withValues(alpha: 0.04),
      highlightColor: InfraColors.royalBlue.withValues(alpha: 0.08),
      splashColor: InfraColors.royalBlue.withValues(alpha: 0.10),
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: InfraColors.navy,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        titleTextStyle: InfraType.screenTitle,
        iconTheme: IconThemeData(color: Colors.white, size: 22),
        actionsIconTheme: IconThemeData(color: Colors.white, size: 22),
        toolbarHeight: 60,
      ),
      cardTheme: CardThemeData(
        color: InfraColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: InfraRadius.lgAll,
          side: const BorderSide(color: InfraColors.border),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: InfraColors.royalBlue,
          foregroundColor: Colors.white,
          disabledBackgroundColor: InfraColors.royalBlue.withValues(alpha: 0.38),
          disabledForegroundColor: Colors.white,
          minimumSize: const Size(56, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: InfraRadius.mdAll),
          textStyle: InfraType.button,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: InfraColors.royalBlue,
          foregroundColor: Colors.white,
          minimumSize: const Size(56, 48),
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: InfraRadius.mdAll),
          textStyle: InfraType.button,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: InfraColors.navy,
          minimumSize: const Size(56, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: InfraRadius.mdAll),
          side: const BorderSide(color: InfraColors.border),
          textStyle: InfraType.button.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: InfraColors.royalBlue,
          minimumSize: const Size(44, 44),
          textStyle: InfraType.button.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(44, 44),
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: InfraColors.navy,
        foregroundColor: Colors.white,
        elevation: 2,
        focusElevation: 2,
        hoverElevation: 3,
        highlightElevation: 1,
        shape: RoundedRectangleBorder(borderRadius: InfraRadius.lgAll),
        extendedTextStyle: InfraType.button,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: InfraColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: outline,
        enabledBorder: outline,
        focusedBorder: outline.copyWith(
          borderSide: const BorderSide(color: InfraColors.royalBlue, width: 1.5),
        ),
        errorBorder: outline.copyWith(
          borderSide: const BorderSide(color: InfraColors.red),
        ),
        focusedErrorBorder: outline.copyWith(
          borderSide: const BorderSide(color: InfraColors.red, width: 1.5),
        ),
        disabledBorder: outline.copyWith(
          borderSide: BorderSide(
            color: InfraColors.border.withValues(alpha: 0.7),
          ),
        ),
        hintStyle: InfraType.supporting,
        labelStyle: InfraType.label.copyWith(color: InfraColors.textSecondary),
        floatingLabelStyle: InfraType.label.copyWith(
          color: InfraColors.royalBlue,
        ),
        errorStyle: InfraType.caption.copyWith(color: InfraColors.red),
        prefixIconColor: InfraColors.textSecondary,
        suffixIconColor: InfraColors.textSecondary,
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        elevation: 0,
        backgroundColor: InfraColors.navy,
        surfaceTintColor: Colors.transparent,
        indicatorColor: InfraColors.royalBlue.withValues(alpha: 0.28),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 22,
            color: states.contains(WidgetState.selected)
                ? InfraColors.gold
                : Colors.white70,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => InfraType.nav.copyWith(
            color: states.contains(WidgetState.selected)
                ? InfraColors.gold
                : Colors.white70,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w600,
          ),
        ),
      ),
      navigationRailTheme: const NavigationRailThemeData(
        backgroundColor: InfraColors.navy,
        selectedIconTheme: IconThemeData(color: InfraColors.gold, size: 22),
        unselectedIconTheme: IconThemeData(color: Colors.white70, size: 22),
        selectedLabelTextStyle: TextStyle(
          color: InfraColors.gold,
          fontWeight: FontWeight.w700,
          fontSize: 11,
        ),
        unselectedLabelTextStyle: TextStyle(
          color: Colors.white70,
          fontWeight: FontWeight.w600,
          fontSize: 11,
        ),
        indicatorColor: Color(0x471D74F5),
      ),
      tabBarTheme: const TabBarThemeData(
        indicatorColor: InfraColors.gold,
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white70,
        dividerColor: Colors.transparent,
        labelStyle: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        unselectedLabelStyle: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: InfraColors.surface,
        selectedColor: InfraColors.royalBlue.withValues(alpha: 0.12),
        disabledColor: InfraColors.surfaceMuted,
        side: const BorderSide(color: InfraColors.border),
        labelStyle: InfraType.caption.copyWith(
          color: InfraColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
        secondaryLabelStyle: InfraType.caption.copyWith(
          color: InfraColors.royalBlue,
          fontWeight: FontWeight.w700,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        shape: RoundedRectangleBorder(borderRadius: InfraRadius.pillAll),
        showCheckmark: false,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: InfraColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: InfraRadius.lgAll),
        titleTextStyle: InfraType.section.copyWith(fontSize: 17),
        contentTextStyle: InfraType.body,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: InfraColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        showDragHandle: true,
        dragHandleColor: InfraColors.border,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: InfraColors.navy,
        contentTextStyle: InfraType.body.copyWith(color: Colors.white),
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: InfraRadius.mdAll),
      ),
      tooltipTheme: TooltipThemeData(
        waitDuration: InfraMotion.standard,
        decoration: BoxDecoration(
          color: InfraColors.navy,
          borderRadius: InfraRadius.smAll,
        ),
        textStyle: InfraType.caption.copyWith(color: Colors.white),
      ),
      dividerTheme: const DividerThemeData(
        color: InfraColors.divider,
        thickness: 1,
        space: 1,
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: InfraColors.navy,
        textColor: InfraColors.textPrimary,
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        minVerticalPadding: 12,
        titleTextStyle: InfraType.cardTitle,
        subtitleTextStyle: InfraType.supporting,
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        side: const BorderSide(color: InfraColors.disabled, width: 1.5),
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? InfraColors.royalBlue
              : null,
        ),
        checkColor: const WidgetStatePropertyAll(Colors.white),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.white
              : InfraColors.surface,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? InfraColors.royalBlue
              : InfraColors.border,
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: InfraColors.royalBlue,
        linearTrackColor: InfraColors.border,
        circularTrackColor: InfraColors.divider,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: InfraColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: InfraRadius.mdAll,
          side: const BorderSide(color: InfraColors.border),
        ),
        textStyle: InfraType.body,
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: InfraColors.surface,
          border: outline,
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: InfraColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: InfraRadius.lgAll),
        headerBackgroundColor: InfraColors.navy,
        headerForegroundColor: Colors.white,
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: InfraColors.surface,
        shape: RoundedRectangleBorder(borderRadius: InfraRadius.lgAll),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thickness: const WidgetStatePropertyAll(6),
        radius: const Radius.circular(8),
        thumbColor: WidgetStatePropertyAll(
          InfraColors.navy.withValues(alpha: 0.28),
        ),
      ),
    );
  }

  /// Status color mapping for project statuses and fund statuses.
  static Color statusColor(String status) {
    switch (status) {
      case 'active':
      case 'fully_received':
        return InfraColors.green;
      case 'planning':
      case 'sanctioned':
        return InfraColors.royalBlue;
      case 'completed':
        return InfraColors.royalBlue;
      case 'on_hold':
      case 'delayed':
      case 'partially_received':
        return InfraColors.orange;
      case 'cancelled':
        return InfraColors.red;
      default:
        return InfraColors.textSecondary;
    }
  }
}

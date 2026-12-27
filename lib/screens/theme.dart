import 'package:material_ui/material_ui.dart';

const wideWindowWidth = 600.0;
const contentWidth = 560.0;

const paddingWithoutStatusBar = EdgeInsets.only(top: 12);

const titleTextStyle = TextStyle(fontSize: 18, fontWeight: FontWeight.w600);

const _darkGreen = Color(0xff0f3d3e);

const inkOnParticipantColor = _darkGreen;

const _participantColors = [
  Color(0xffffcc5c),
  Color(0xffff8667),
  Color(0xff6fcdbb),
  Color(0xffb7a6f2),
  Color(0xff8fc3f5),
  Color(0xfff3a6c4),
  Color(0xffc3d86b),
  Color(0xffe3b98f),
];

Color participantColor(int position) =>
    _participantColors[position % _participantColors.length];

final lightTheme = _theme(
  ColorScheme.fromSeed(seedColor: _darkGreen).copyWith(
    primary: _darkGreen,
    onPrimary: const Color(0xffffffff),
    secondary: const Color(0xff1b7f7a),
    surface: const Color(0xffffffff),
    onSurface: _darkGreen,
    onSurfaceVariant: const Color(0xff52716f),
    surfaceContainerLow: const Color(0xfff3f7f6),
    surfaceContainerHigh: const Color(0xffffffff),
    surfaceContainerHighest: const Color(0xffeef4f2),
    outline: const Color(0xff52716f),
    outlineVariant: const Color(0xffd5e2df),
    error: const Color(0xffa8321a),
  ),
);

final darkTheme = _theme(
  ColorScheme.fromSeed(
    seedColor: _darkGreen,
    brightness: Brightness.dark,
  ).copyWith(
    primary: const Color(0xffffcc5c),
    onPrimary: _darkGreen,
    secondary: const Color(0xffffcc5c),
    surface: const Color(0xff0d2a2b),
    onSurface: const Color(0xffeaf4f1),
    onSurfaceVariant: const Color(0xff9dbab6),
    surfaceContainerLow: const Color(0xff0a2223),
    surfaceContainerHigh: const Color(0xff123334),
    surfaceContainerHighest: const Color(0xff173a3b),
    outline: const Color(0xff9dbab6),
    outlineVariant: const Color(0xff24494a),
    error: const Color(0xffff9d85),
  ),
);

ThemeData _theme(ColorScheme colors) {
  final focusRing = WidgetStateProperty.resolveWith(
    (states) => states.contains(WidgetState.focused)
        ? BorderSide(color: colors.secondary, width: 2)
        : null,
  );
  final buttonShape = WidgetStatePropertyAll(
    RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
  );
  UnderlineInputBorder underlined(BorderSide side) => UnderlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: side,
  );
  final focusedField = underlined(
    BorderSide(color: colors.secondary, width: 2),
  );
  final wrongField = underlined(BorderSide(color: colors.error, width: 2));

  return ThemeData(
    colorScheme: colors,
    scaffoldBackgroundColor: colors.surface,
    focusColor: colors.secondary.withValues(alpha: .24),
    listTileTheme: ListTileThemeData(
      leadingAndTrailingTextStyle: TextStyle(
        color: colors.onSurface,
        fontSize: 16,
      ),
    ),
    dividerTheme: DividerThemeData(color: colors.outlineVariant),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(side: focusRing, shape: buttonShape),
    ),
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(side: focusRing, shape: buttonShape),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        side: WidgetStateProperty.resolveWith(
          (states) =>
              focusRing.resolve(states) ??
              BorderSide(color: colors.outlineVariant),
        ),
        shape: buttonShape,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(style: ButtonStyle(side: focusRing)),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        foregroundColor: colors.onSurfaceVariant,
        selectedBackgroundColor: colors.primary,
        selectedForegroundColor: colors.onPrimary,
        side: BorderSide(color: colors.outlineVariant),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    chipTheme: ChipThemeData(
      selectedColor: colors.primary,
      checkmarkColor: colors.onPrimary,
      side: WidgetStateBorderSide.resolveWith((states) {
        final isSelected = states.contains(WidgetState.selected);
        if (states.contains(WidgetState.focused)) {
          return BorderSide(
            color: isSelected ? colors.outline : colors.secondary,
            width: 2,
          );
        }
        return BorderSide(
          color: isSelected ? colors.primary : colors.outlineVariant,
        );
      }),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: colors.surfaceContainerHighest,
      border: underlined(BorderSide.none),
      enabledBorder: underlined(BorderSide.none),
      focusedBorder: focusedField,
      errorBorder: wrongField,
      focusedErrorBorder: wrongField,
      errorMaxLines: 20,
      helperMaxLines: 20,
    ),
  );
}

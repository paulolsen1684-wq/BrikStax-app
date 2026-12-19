// lib/services/theme_service.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_themes.dart';
import '../theme/tokens.dart';
import '../providers/collection.dart';
import '../modules/avatar/services/dev_mode.dart';
import 'package:flutter/services.dart';
 
 
class ThemeService extends ChangeNotifier {
  ThemeService._();
  static final instance = ThemeService._();
 
  static const _themeKey = 'brik_theme';
  // ThemeMode is always inferred from the theme's isDark flag — never stored.
 
  BrikTheme _theme = BrikTheme.darkBrick;
 
  BrikTheme get currentTheme => _theme;
  ThemeMode get themeMode => _inferMode(_theme);
 
  String get themeName =>
      allThemeMeta.firstWhere((m) => m.id == _theme).name;
 
  ThemeMode _inferMode(BrikTheme t) =>
      BrikColors.forTheme(t).isDark ? ThemeMode.dark : ThemeMode.light;
 
  // ── Init from prefs ────────────────────────────────────────────────────────
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final savedTheme = prefs.getString(_themeKey);
    _theme = BrikTheme.values.firstWhere(
      (t) => t.name == savedTheme,
      orElse: () => BrikTheme.darkBrick,
    );
    await prefs.remove('brik_theme_mode');
    notifyListeners();
  }
 
  // ── Apply a theme ──────────────────────────────────────────────────────────
  Future<void> setTheme(BrikTheme theme) async {
    _theme = theme;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, theme.name);
    notifyListeners();
  }
 
  // ── setMode kept for API compatibility but is now a no-op ─────────────────
  Future<void> setMode(ThemeMode mode) async {}
 
  // ── Build ThemeData ────────────────────────────────────────────────────────
  ThemeData buildTheme(BrikTheme t) {
    final c = BrikColors.forTheme(t);
    final border = c.flat
        ? BorderSide(color: c.hairline, width: 1)
        : BorderSide(color: c.cardBorder, width: 2.5);
    final cardRadius = c.flat ? BrikRadius.card : 12.0;
    final sheetRadius = c.flat ? BrikRadius.card : 20.0;
    return ThemeData(
      useMaterial3: true,
      brightness: c.isDark ? Brightness.dark : Brightness.light,
      scaffoldBackgroundColor: c.surface,
      extensions: [c],
      colorScheme: c.isDark
          ? ColorScheme.dark(
              primary: c.primary, secondary: c.primary,
              surface: c.surface2, onPrimary: Colors.white)
          : ColorScheme.light(
              primary: c.primary, secondary: c.primary,
              surface: c.cardBg, onPrimary: Colors.white),
      appBarTheme: AppBarTheme(
        backgroundColor: c.headerBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        systemOverlayStyle: c.isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      ),
      cardTheme: CardThemeData(
        color: c.cardBg, elevation: 0, margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius), side: border),
      ),
      dividerTheme: DividerThemeData(
          color: c.flat ? c.hairline : c.surface3,
          thickness: c.flat ? 1 : 1.5, space: 0),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: c.inputFill,
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(BrikRadius.control),
            borderSide: c.flat ? border : BorderSide(color: c.surface3, width: 2)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(BrikRadius.control),
            borderSide: c.flat ? border : BorderSide(color: c.surface3, width: 2)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(BrikRadius.control),
            borderSide: BorderSide(color: c.primary, width: c.flat ? 1.5 : 2.5)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.surface2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: c.primary),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BrikRadius.card), side: border),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.flat ? c.surfaceElevated : c.cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
              top: Radius.circular(sheetRadius)),
          side: border,
        ),
      ),
    );
  }
 
  ThemeData get lightTheme => buildTheme(
      BrikColors.forTheme(_theme).isDark ? BrikTheme.classic : _theme);
  ThemeData get darkTheme  => buildTheme(
      BrikColors.forTheme(_theme).isDark ? _theme : BrikTheme.darkBrick);
  ThemeData get activeTheme => buildTheme(_theme);
 
  /// Themes shown in the picker. The Concept 2 `slate` palette is a
  /// redesign preview: hidden entirely (not even as "locked") unless dev
  /// mode is on.
  List<BrikThemeMeta> get visibleThemeMeta => [
    for (final m in allThemeMeta)
      if (m.id != BrikTheme.slate || DevMode.instance.isOn) m,
  ];

  // ── Unlock check ───────────────────────────────────────────────────────────
  // Dev mode short-circuits this to unlock every theme, regardless of
  // collection contents. See DevMode.isOn (toggled via the magic set number).
  Set<BrikTheme> unlockedThemes(CollectionProvider col) {
    if (DevMode.instance.isOn) {
      return BrikTheme.values.toSet();
    }
 
    final sets   = col.sets;
    final market = col.totalMarket;
    final unlocked = <BrikTheme>{BrikTheme.classic, BrikTheme.darkBrick};
 
    if (sets.where((s) =>
        s.theme?.toLowerCase().contains('star wars') ?? false).length >= 5)
      unlocked.add(BrikTheme.starWars);
 
    if (sets.where((s) =>
        s.theme?.toLowerCase().contains('ninjago') ?? false).length >= 3)
      unlocked.add(BrikTheme.ninjago);
 
    if (sets.where((s) =>
        s.theme?.toLowerCase().contains('city') ?? false).length >= 10)
      unlocked.add(BrikTheme.city);
 
    if (sets.any((s) =>
        (s.theme?.toLowerCase().contains('botanical') ?? false) ||
        (s.subtheme?.toLowerCase().contains('botanical') ?? false)))
      unlocked.add(BrikTheme.botanical);
 
    if (market >= 10000) unlocked.add(BrikTheme.icons);
 
    if (sets.any((s) =>
        (s.theme?.toLowerCase().contains('space') ?? false) ||
        (s.theme?.toLowerCase().contains('classic') ?? false)))
      unlocked.add(BrikTheme.spaceClassic);
 
    return unlocked;
  }
}
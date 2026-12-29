// lib/services/theme_service.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';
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
 
  static const _marketKey = 'market_default_2_5';

  BrikTheme _theme = BrikTheme.slate;
 
  BrikTheme get currentTheme => _theme;
  String get themeName =>
      allThemeMeta.firstWhere((m) => m.id == _theme).name;
 
  // ── Init from prefs ────────────────────────────────────────────────────────
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    // Everyone starts on Market once, whatever they had before 2.5.0. Their
    // own choice sticks after that.
    if (!(prefs.getBool(_marketKey) ?? false)) {
      await prefs.setString(_themeKey, BrikTheme.slate.name);
      await prefs.setBool(_marketKey, true);
    }
    final savedTheme = prefs.getString(_themeKey);
    _theme = BrikTheme.values.firstWhere(
      (t) => t.name == savedTheme,
      orElse: () => BrikTheme.slate,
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
 
  // ── Build ThemeData ────────────────────────────────────────────────────────
  ThemeData buildTheme(BrikTheme t) {
    final c = BrikColors.forTheme(t);
    final border = BorderSide(color: c.hairline, width: 1);
    const cardRadius = BrikRadius.card, sheetRadius = BrikRadius.card;
    return ThemeData(
      useMaterial3: true,
      brightness: c.isDark ? Brightness.dark : Brightness.light,
      scaffoldBackgroundColor: c.surface,
      extensions: [c],
      colorScheme: c.isDark
          ? ColorScheme.dark(
              primary: c.primary, secondary: c.primary,
              surface: c.surface2, onPrimary: c.onPrimary)
          : ColorScheme.light(
              primary: c.primary, secondary: c.primary,
              surface: c.cardBg, onPrimary: c.onPrimary),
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
          color: c.hairline, thickness: 1, space: 0),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: c.inputFill,
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(BrikRadius.control),
            borderSide: border),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(BrikRadius.control),
            borderSide: border),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(BrikRadius.control),
            borderSide: BorderSide(color: c.primary, width: 1.5)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.surface2,
        // Without this the text takes the bar's own color.
        contentTextStyle: BrikType.ui(size: 14, color: c.tx),
        actionTextColor: c.primary,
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
        backgroundColor: c.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
              top: Radius.circular(sheetRadius)),
          side: border,
        ),
      ),
    );
  }
 
  ThemeData get activeTheme {
    BT.c = BrikColors.forTheme(_theme);
    return buildTheme(_theme);
  }
 
  // ── Unlock check ───────────────────────────────────────────────────────────
  // Dev mode short-circuits this to unlock every theme, regardless of
  // collection contents. See DevMode.isOn (toggled via the magic set number).
  Set<BrikTheme> unlockedThemes(CollectionProvider col) {
    if (DevMode.instance.isOn) {
      return BrikTheme.values.toSet();
    }
 
    final sets   = col.sets;
    final market = col.totalMarket;
    final unlocked = <BrikTheme>{
      BrikTheme.slate, BrikTheme.classic, BrikTheme.darkBrick};
 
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
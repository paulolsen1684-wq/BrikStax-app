// lib/theme/app_themes.dart — BrikStax Theme System
import 'package:flutter/material.dart';

// ── Theme IDs ─────────────────────────────────────────────────────────────────
enum BrikTheme {
  classic,
  darkBrick,
  starWars,
  ninjago,
  city,
  botanical,
  icons,
  spaceClassic,
  // "Market": deep slate and gold, the default since 2.5.0. Append-only
  // (persisted by .name).
  slate,
}

// ── Theme metadata (name, emoji, unlock condition) ────────────────────────────
class BrikThemeMeta {
  final BrikTheme id;
  final String    name;
  final String    emoji;
  final String    description;
  final String    unlockCondition;
  final bool      alwaysUnlocked;

  const BrikThemeMeta({
    required this.id,
    required this.name,
    required this.emoji,
    required this.description,
    required this.unlockCondition,
    this.alwaysUnlocked = false,
  });
}

const List<BrikThemeMeta> allThemeMeta = [
  BrikThemeMeta(
    id: BrikTheme.slate,
    name: 'Market',
    emoji: '📈',
    description: 'Deep slate and gold. The BrikStax look.',
    unlockCondition: 'Always unlocked',
    alwaysUnlocked: true,
  ),
  BrikThemeMeta(
    id: BrikTheme.classic,
    name: 'Classic',
    emoji: '🟡',
    description: 'The original BrikStax look. Yellow on cream.',
    unlockCondition: 'Default theme',
    alwaysUnlocked: true,
  ),
  BrikThemeMeta(
    id: BrikTheme.darkBrick,
    name: 'Dark Brick',
    emoji: '🖤',
    description: 'Yellow on pure black. Easy on the eyes.',
    unlockCondition: 'Default dark theme',
    alwaysUnlocked: true,
  ),
  BrikThemeMeta(
    id: BrikTheme.starWars,
    name: 'Star Wars',
    emoji: '⭐',
    description: 'Imperial red and space black. Feel the Force.',
    unlockCondition: 'Own 5+ Star Wars sets',
  ),
  BrikThemeMeta(
    id: BrikTheme.ninjago,
    name: 'NINJAGO',
    emoji: '🥷',
    description: 'Spinjitzu red and storm grey. Ninja go!',
    unlockCondition: 'Own 3+ NINJAGO sets',
  ),
  BrikThemeMeta(
    id: BrikTheme.city,
    name: 'City',
    emoji: '🏙️',
    description: 'Sky blue and city concrete. Urban collector.',
    unlockCondition: 'Own 10+ City sets',
  ),
  BrikThemeMeta(
    id: BrikTheme.botanical,
    name: 'Botanical',
    emoji: '🌿',
    description: 'Leaf green and warm cream. For the plant parent.',
    unlockCondition: 'Own any Botanical Collection set',
  ),
  BrikThemeMeta(
    id: BrikTheme.icons,
    name: 'Icons',
    emoji: '👑',
    description: 'Deep navy and gold. Reserved for serious collectors.',
    unlockCondition: '\$10,000+ portfolio value',
  ),
  BrikThemeMeta(
    id: BrikTheme.spaceClassic,
    name: 'Space Classic',
    emoji: '🚀',
    description: 'Retro space blue and grey. Classic 80s vibes.',
    unlockCondition: 'Own any Classic Space set',
  ),
];

// ── Semantic color palette per theme ─────────────────────────────────────────
class BrikStaxColors extends ThemeExtension<BrikStaxColors> {
  final Color surface, surface2, surface3;
  final Color cardBg, cardBorder;
  final Color primary, primaryDark;
  final Color tx, tx2, tx3, txMuted;
  final Color headerBg, headerBorder;
  final Color navBg, navActive, navInactive;
  final Color inputFill, shadowColor;
  final bool  isDark;

  // ── Concept 2 tokens ──────────────────────────────────────────────────────
  // Optional so the original palettes didn't need touching: each getter
  // falls back to what those palettes already used, so existing themes
  // render exactly as before. Only `slate` sets them all.
  final Color? _surfaceElevated, _hairline, _positive, _negative,
      _warning, _sealed, _opened;

  Color get surfaceElevated => _surfaceElevated ?? surface3;
  Color get hairline        => _hairline ?? cardBorder;
  Color get positive        => _positive ?? (isDark
      ? const Color(0xFF2ECC71) : const Color(0xFF0A7A3C));
  Color get negative        => _negative ?? (isDark
      ? const Color(0xFFFF6B6B) : const Color(0xFFC4201F));
  Color get warning         => _warning  ?? (isDark
      ? const Color(0xFFE08A34) : const Color(0xFFA84E00));
  Color get sealed          => _sealed   ?? (isDark
      ? const Color(0xFFF5B942) : const Color(0xFF8F6400));
  Color get opened          => _opened   ?? (isDark
      ? const Color(0xFF6BA8E5) : const Color(0xFF1B62AE));

  /// Text and icons on a button filled with [primary].
  Color get onPrimary => on(primary);
  /// White or near-black, whichever stands out more.
  static Color on(Color fill) {
    const dark = Color(0xFF17120A);
    final l = fill.computeLuminance() + .05;
    return 1.05 / l > l / (dark.computeLuminance() + .05) ? Colors.white : dark;
  }

  /// Tinted fill behind a colored label (e.g. green % on a dark green pill).
  Color tint(Color c) => Color.alphaBlend(
      c.withValues(alpha: isDark ? .16 : .12), isDark ? cardBg : Colors.white);

  const BrikStaxColors({
    required this.surface,  required this.surface2,  required this.surface3,
    required this.cardBg,   required this.cardBorder,
    required this.primary,  required this.primaryDark,
    required this.tx,       required this.tx2,
    required this.tx3,      required this.txMuted,
    required this.headerBg, required this.headerBorder,
    required this.navBg,    required this.navActive,    required this.navInactive,
    required this.inputFill, required this.shadowColor,
    this.isDark = false,
    Color? surfaceElevated, Color? hairline, Color? positive,
    Color? negative, Color? warning, Color? sealed, Color? opened,
  })  : _surfaceElevated = surfaceElevated, _hairline = hairline,
        _positive = positive, _negative = negative, _warning = warning,
        _sealed = sealed, _opened = opened;

  @override
  BrikStaxColors copyWith({
    Color? surface, Color? surface2, Color? surface3,
    Color? cardBg, Color? cardBorder, Color? primary, Color? primaryDark,
    Color? tx, Color? tx2, Color? tx3, Color? txMuted,
    Color? headerBg, Color? headerBorder, Color? navBg,
    Color? navActive, Color? navInactive, Color? inputFill,
    Color? shadowColor, bool? isDark,
    Color? surfaceElevated, Color? hairline, Color? positive,
    Color? negative, Color? warning, Color? sealed, Color? opened,
  }) => BrikStaxColors(
    surfaceElevated: surfaceElevated ?? _surfaceElevated,
    hairline:        hairline        ?? _hairline,
    positive:        positive        ?? _positive,
    negative:        negative        ?? _negative,
    warning:         warning         ?? _warning,
    sealed:          sealed          ?? _sealed,
    opened:          opened          ?? _opened,
    surface:      surface      ?? this.surface,
    surface2:     surface2     ?? this.surface2,
    surface3:     surface3     ?? this.surface3,
    cardBg:       cardBg       ?? this.cardBg,
    cardBorder:   cardBorder   ?? this.cardBorder,
    primary:      primary      ?? this.primary,
    primaryDark:  primaryDark  ?? this.primaryDark,
    tx:           tx           ?? this.tx,
    tx2:          tx2          ?? this.tx2,
    tx3:          tx3          ?? this.tx3,
    txMuted:      txMuted      ?? this.txMuted,
    headerBg:     headerBg     ?? this.headerBg,
    headerBorder: headerBorder ?? this.headerBorder,
    navBg:        navBg        ?? this.navBg,
    navActive:    navActive    ?? this.navActive,
    navInactive:  navInactive  ?? this.navInactive,
    inputFill:    inputFill    ?? this.inputFill,
    shadowColor:  shadowColor  ?? this.shadowColor,
    isDark:       isDark       ?? this.isDark,
  );

  @override
  BrikStaxColors lerp(BrikStaxColors? other, double t) {
    if (other == null) return this;
    return BrikStaxColors(
      surface:      Color.lerp(surface,      other.surface,      t)!,
      surface2:     Color.lerp(surface2,     other.surface2,     t)!,
      surface3:     Color.lerp(surface3,     other.surface3,     t)!,
      cardBg:       Color.lerp(cardBg,       other.cardBg,       t)!,
      cardBorder:   Color.lerp(cardBorder,   other.cardBorder,   t)!,
      primary:      Color.lerp(primary,      other.primary,      t)!,
      primaryDark:  Color.lerp(primaryDark,  other.primaryDark,  t)!,
      tx:           Color.lerp(tx,           other.tx,           t)!,
      tx2:          Color.lerp(tx2,          other.tx2,          t)!,
      tx3:          Color.lerp(tx3,          other.tx3,          t)!,
      txMuted:      Color.lerp(txMuted,      other.txMuted,      t)!,
      headerBg:     Color.lerp(headerBg,     other.headerBg,     t)!,
      headerBorder: Color.lerp(headerBorder, other.headerBorder, t)!,
      navBg:        Color.lerp(navBg,        other.navBg,        t)!,
      navActive:    Color.lerp(navActive,    other.navActive,    t)!,
      navInactive:  Color.lerp(navInactive,  other.navInactive,  t)!,
      inputFill:    Color.lerp(inputFill,    other.inputFill,    t)!,
      shadowColor:  Color.lerp(shadowColor,  other.shadowColor,  t)!,
      isDark:       t < 0.5 ? this.isDark : other.isDark,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t),
      hairline:     Color.lerp(hairline, other.hairline, t),
      positive:     Color.lerp(positive, other.positive, t),
      negative:     Color.lerp(negative, other.negative, t),
      warning:      Color.lerp(warning,  other.warning,  t),
      sealed:       Color.lerp(sealed,   other.sealed,   t),
      opened:       Color.lerp(opened,   other.opened,   t),
    );
  }
}

// ── Context extension ─────────────────────────────────────────────────────────
extension BrikStaxThemeX on BuildContext {
  BrikStaxColors get bt =>
      Theme.of(this).extension<BrikStaxColors>() ?? BrikColors.classic;
  bool get isDark => bt.isDark;
}

// ── All color palettes ────────────────────────────────────────────────────────
class BrikColors {
  BrikColors._();

  // The color themes below all use the Market layout (2026-12-19). Primary is
  // used for text and icons as well as buttons, so each one is picked to stay
  // readable on its own cards, not to match the older palettes exactly.
  static const classic = BrikStaxColors(
    surface:      Color(0xFFF4F2ED),
    surface2:     Color(0xFFECE8DF),
    surface3:     Color(0xFFE2DDD2),
    cardBg:       Color(0xFFFFFFFF),
    cardBorder:   Color(0xFFDCD6C9),
    primary:      Color(0xFF8F6400),
    primaryDark:  Color(0xFF6F4E00),
    tx:           Color(0xFF17140E),
    tx2:          Color(0xFF5C574C),
    tx3:          Color(0xFF6E685B),
    txMuted:      Color(0xFF8C8576),
    headerBg:     Color(0xFFF4F2ED),
    headerBorder: Color(0xFFDCD6C9),
    navBg:        Color(0xFFFFFFFF),
    navActive:    Color(0xFF8F6400),
    navInactive:  Color(0xFF5C574C),
    inputFill:    Color(0xFFFFFFFF),
    shadowColor:  Color(0x00000000),
  );

  static const darkBrick = BrikStaxColors(
    surface:      Color(0xFF121212),
    surface2:     Color(0xFF1C1C1C),
    surface3:     Color(0xFF272727),
    cardBg:       Color(0xFF1C1C1C),
    cardBorder:   Color(0xFF313131),
    primary:      Color(0xFFFFCB00),
    primaryDark:  Color(0xFFE6B800),
    tx:           Color(0xFFF2F2F2),
    tx2:          Color(0xFFA8A8A8),
    tx3:          Color(0xFFA8A8A8),
    txMuted:      Color(0xFF7C7C7C),
    headerBg:     Color(0xFF121212),
    headerBorder: Color(0xFF313131),
    navBg:        Color(0xFF1C1C1C),
    navActive:    Color(0xFFFFCB00),
    navInactive:  Color(0xFFA8A8A8),
    inputFill:    Color(0xFF1C1C1C),
    shadowColor:  Color(0x00000000),
    isDark:       true,
  );

  static const starWars = BrikStaxColors(
    surface:      Color(0xFF0C0D11),
    surface2:     Color(0xFF16181E),
    surface3:     Color(0xFF21242C),
    cardBg:       Color(0xFF16181E),
    cardBorder:   Color(0xFF2D313B),
    primary:      Color(0xFFFF5A4D),
    primaryDark:  Color(0xFFD93A2E),
    tx:           Color(0xFFF1F2F4),
    tx2:          Color(0xFF9DA3AF),
    tx3:          Color(0xFF9DA3AF),
    txMuted:      Color(0xFF747A86),
    headerBg:     Color(0xFF0C0D11),
    headerBorder: Color(0xFF2D313B),
    navBg:        Color(0xFF16181E),
    navActive:    Color(0xFFFF5A4D),
    navInactive:  Color(0xFF9DA3AF),
    inputFill:    Color(0xFF16181E),
    shadowColor:  Color(0x00000000),
    isDark:       true,
  );

  static const ninjago = BrikStaxColors(
    surface:      Color(0xFF171614),
    surface2:     Color(0xFF211F1C),
    surface3:     Color(0xFF2D2A26),
    cardBg:       Color(0xFF211F1C),
    cardBorder:   Color(0xFF3A3631),
    primary:      Color(0xFFFF7B45),
    primaryDark:  Color(0xFFDB5A26),
    tx:           Color(0xFFF4F1EC),
    tx2:          Color(0xFFAAA39A),
    tx3:          Color(0xFFAAA39A),
    txMuted:      Color(0xFF7F7870),
    headerBg:     Color(0xFF171614),
    headerBorder: Color(0xFF3A3631),
    navBg:        Color(0xFF211F1C),
    navActive:    Color(0xFFFF7B45),
    navInactive:  Color(0xFFAAA39A),
    inputFill:    Color(0xFF211F1C),
    shadowColor:  Color(0x00000000),
    isDark:       true,
  );

  static const city = BrikStaxColors(
    surface:      Color(0xFFF0F4F8),
    surface2:     Color(0xFFE4EBF2),
    surface3:     Color(0xFFD6E0EA),
    cardBg:       Color(0xFFFFFFFF),
    cardBorder:   Color(0xFFD3DDE7),
    primary:      Color(0xFF1565C0),
    primaryDark:  Color(0xFF0D47A1),
    tx:           Color(0xFF17202B),
    tx2:          Color(0xFF4D5B6B),
    tx3:          Color(0xFF5B6A7B),
    txMuted:      Color(0xFF8493A3),
    headerBg:     Color(0xFFF0F4F8),
    headerBorder: Color(0xFFD3DDE7),
    navBg:        Color(0xFFFFFFFF),
    navActive:    Color(0xFF1565C0),
    navInactive:  Color(0xFF4D5B6B),
    inputFill:    Color(0xFFFFFFFF),
    shadowColor:  Color(0x00000000),
  );

  static const botanical = BrikStaxColors(
    surface:      Color(0xFFF3F6EF),
    surface2:     Color(0xFFE8EDE1),
    surface3:     Color(0xFFDBE3D1),
    cardBg:       Color(0xFFFFFFFF),
    cardBorder:   Color(0xFFD6DFCC),
    primary:      Color(0xFF2A7230),
    primaryDark:  Color(0xFF1B5E20),
    tx:           Color(0xFF18261A),
    tx2:          Color(0xFF4A5D4B),
    tx3:          Color(0xFF586B59),
    txMuted:      Color(0xFF84957F),
    headerBg:     Color(0xFFF3F6EF),
    headerBorder: Color(0xFFD6DFCC),
    navBg:        Color(0xFFFFFFFF),
    navActive:    Color(0xFF2A7230),
    navInactive:  Color(0xFF4A5D4B),
    inputFill:    Color(0xFFFFFFFF),
    shadowColor:  Color(0x00000000),
  );

  static const icons = BrikStaxColors(
    surface:      Color(0xFF0E1526),
    surface2:     Color(0xFF172036),
    surface3:     Color(0xFF212C46),
    cardBg:       Color(0xFF172036),
    cardBorder:   Color(0xFF2D3A57),
    primary:      Color(0xFFDDB04A),
    primaryDark:  Color(0xFFB8860B),
    tx:           Color(0xFFF3EBD6),
    tx2:          Color(0xFFA9A893),
    tx3:          Color(0xFFA9A893),
    txMuted:      Color(0xFF7B7B70),
    headerBg:     Color(0xFF0E1526),
    headerBorder: Color(0xFF2D3A57),
    navBg:        Color(0xFF172036),
    navActive:    Color(0xFFDDB04A),
    navInactive:  Color(0xFFA9A893),
    inputFill:    Color(0xFF172036),
    shadowColor:  Color(0x00000000),
    isDark:       true,
  );

  static const spaceClassic = BrikStaxColors(
    surface:      Color(0xFF141A2B),
    surface2:     Color(0xFF1D253A),
    surface3:     Color(0xFF28324B),
    cardBg:       Color(0xFF1D253A),
    cardBorder:   Color(0xFF35415E),
    primary:      Color(0xFF86ADF5),
    primaryDark:  Color(0xFF5B86D6),
    tx:           Color(0xFFE9EEFC),
    tx2:          Color(0xFF9DABCB),
    tx3:          Color(0xFF9DABCB),
    txMuted:      Color(0xFF717F9E),
    headerBg:     Color(0xFF141A2B),
    headerBorder: Color(0xFF35415E),
    navBg:        Color(0xFF1D253A),
    navActive:    Color(0xFF86ADF5),
    navInactive:  Color(0xFF9DABCB),
    inputFill:    Color(0xFF1D253A),
    shadowColor:  Color(0x00000000),
    isDark:       true,
  );

  // Concept 2 spec palette (2026-12-17).
  static const slate = BrikStaxColors(
    surface:      Color(0xFF0F141A),  // background
    surface2:     Color(0xFF161D26),  // surface
    surface3:     Color(0xFF1E2733),  // surfaceElevated
    cardBg:       Color(0xFF161D26),
    cardBorder:   Color(0xFF263241),
    primary:      Color(0xFFF5B942),  // accentGold
    primaryDark:  Color(0xFFD99E2B),
    tx:           Color(0xFFF2F5F9),
    tx2:          Color(0xFF8A99AD),
    tx3:          Color(0xFF8A99AD),
    txMuted:      Color(0xFF6B788A),
    headerBg:     Color(0xFF0F141A),
    headerBorder: Color(0xFF263241),
    navBg:        Color(0xFF161D26),
    navActive:    Color(0xFFF5B942),
    navInactive:  Color(0xFF8A99AD),
    inputFill:    Color(0xFF161D26),
    shadowColor:  Color(0x00000000),
    isDark:       true,
    surfaceElevated: Color(0xFF1E2733),
    hairline:     Color(0xFF263241),
    positive:     Color(0xFF2ECC71),
    negative:     Color(0xFFFF6B6B),
    warning:      Color(0xFFD9822B),
    sealed:       Color(0xFFF5B942),
    opened:       Color(0xFF5B9BD5),
  );

  static BrikStaxColors forTheme(BrikTheme t) => switch (t) {
    BrikTheme.slate        => slate,
    BrikTheme.classic      => classic,
    BrikTheme.darkBrick    => darkBrick,
    BrikTheme.starWars     => starWars,
    BrikTheme.ninjago      => ninjago,
    BrikTheme.city         => city,
    BrikTheme.botanical    => botanical,
    BrikTheme.icons        => icons,
    BrikTheme.spaceClassic => spaceClassic,
  };
}

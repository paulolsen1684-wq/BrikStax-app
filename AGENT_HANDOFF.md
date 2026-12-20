# BrikStax Glassmorphism Design Implementation - Agent Handoff

## Project Overview
**BrikStax** is a Flutter cross-platform LEGO collection tracker (iOS/Android). Users track sets, see market values, earn cosmetics via Daily 5 checkins, share to community feed, and discover deals. Currently at **v2.4.1+11** with both Android & iOS builds submitted to stores (2026-09-09).

**This Task**: Replace the current flat design with a **modern glassmorphism aesthetic** (dark backgrounds, frosted glass cards with blur effects, gradients, soft shadows).

---

## Design System Reference
**Colors** (`lib/theme/app_theme.dart` - BT class):
- **Primary**: #FFCB00 (yellow), #FFD740 (bright yellow)
- **Background**: #0A0907 (ink/dark), #F2EFE9 (cream - use dark now)
- **Text**: #0A0907 (ink), #555555 (tx2), #888888 (tx3), #B0A898 (muted)
- **Accents**: #00A850 (green), #E3000B (red), #006CB7 (blue), #FF6B00 (orange)
- **Shadows**: `[BoxShadow(color: ink, offset: Offset(3, 3))]` (hard) → update to soft blur shadows

**Typography** (Google Fonts):
- **Display**: Bebas Neue (24px+, letterSpacing: 0.04em)
- **Body**: Space Grotesk (14px, weight 700)
- **Mono**: DM Mono (12px, weight 400)

**Spacing**: 16px base grid
**Border Radius**: Currently 2.5px (update to 16-24px for modern look)
**Border Width**: 2.5px hard borders (replace with soft glassmorphism borders)

---

## Current App Architecture

### Key Files to Know
- `lib/main.dart` - Startup, theme init, MultiProvider setup
- `lib/theme/app_theme.dart` - Design tokens, ThemeData
- `lib/screens/dashboard.dart` - **HOME SCREEN** (primary target)
- `lib/screens/inventory.dart` - Collection view
- `lib/screens/set_detail.dart` - Set detail view
- `lib/services/` - API, database, auth
- `lib/widgets/` - Shared UI components
- `lib/models/` - Data models (LegoSet, AvatarState, etc.)

### State Management
- Mostly **ChangeNotifier singletons** (not Provider pattern), though `CollectionProvider`/`WishlistService`/`CommunityService`/`MinifigService` are also registered in `MultiProvider` — everything else is accessed straight off `.instance`
- Key singletons: `AchievementService` (drives the avatar/cosmetics state — there is no separate `AvatarService`), `CommunityService`, `WishlistService`
- Access via `.instance` (e.g., `AchievementService.instance`)

### Theme Access
- Use `BT` class static properties for colors, shadows, text styles
- `ThemeService` drives `MaterialApp.theme` via top-level `ListenableBuilder`
- No color tokens on theme - BT class is the source of truth

---

## Glassmorphism Design Details

### Visual Style (from mockups at `https://claude.ai/artifact/2QEHfYm7CWG5WaH4ZWefce`)
**Dark Theme Base**:
- Background: `linear-gradient(135deg, #0A0907 0%, #1a1512 100%)`
- Use `scaffoldBackgroundColor: Colors.transparent` + `Gradient` in Container

**Card/Container Style**:
```dart
// BoxDecoration has no blur property -- real blur needs BackdropFilter
// wrapping the widget, with the tint/border/shadow on a child Container.
ClipRRect(
  borderRadius: BorderRadius.circular(20),
  child: BackdropFilter(
    filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
    child: Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),  // Frosted glass tint
        border: Border.all(color: Colors.white.withOpacity(0.15)),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 32, offset: Offset(0, 8))],
      ),
      child: child,
    ),
  ),
)
```

**Gradient Text** (on accents):
```dart
ShaderMask(
  shaderCallback: (bounds) => LinearGradient(
    colors: [BT.yellow, BT.yellow2],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  ).createShader(bounds),
  child: Text('Value', style: BT.display(size: 40, color: Colors.white)),
)
```

**Color-Coded Glass Overlays** (per category):
- Yellow accent: `rgba(255, 203, 0, 0.12)` + border `rgba(255, 203, 0, 0.2)`
- Green: `rgba(0, 168, 80, 0.12)` + border `rgba(0, 168, 80, 0.2)`
- Blue: `rgba(0, 108, 183, 0.12)` + border `rgba(0, 108, 183, 0.2)`
- Red: `rgba(227, 0, 11, 0.12)` + border `rgba(227, 0, 11, 0.2)`

---

## Implementation Approach

### Home Screen Redesign (`lib/screens/dashboard.dart`)
**Current**: Flat cards, light background, hard borders, lots of spacing
**Target**: 
1. Dark gradient background
2. Glassmorphic stat cards (blur, transparency)
3. Gradient text on key metrics
4. Color-coded overlays
5. Soft shadows, rounded corners (20px)
6. Same data flow, new visuals

**Structure to match mockup**:
1. Header (BrikStax title + stat summary)
2. Main stat card (Market Value - large, prominent)
3. Split stat cards (Sealed/Opened counts)
4. Quick action buttons (+ ADD, SCAN)
5. Sections below (Wishlist, Daily 5, etc.)

### Build & Test Workflow
1. **Local build**: `flutter run -v`
2. **Android device**: Connect USB-debugged Android phone
3. **Test each component**:
   - Gradient backgrounds render
   - Blur effects show (may need `--enable-impeller` on older Android)
   - Shadows appear soft, not hard
   - Text contrast readable on dark bg
   - Hot reload works for iteration
4. **Final APK**: `flutter build apk --release`

---

## Dependencies & Plugins
- **flutter_svg**: Vector icons
- **google_fonts**: Font loading (already in use)
- **provider**: State management (minimal use - mostly singletons)
- **image_picker**, **camera**: Media capture
- **barcode_scan2**: Barcode scanning
- **sentry_flutter**: Crash reporting

No extra dependencies needed for glassmorphism - use native Flutter widgets + ImageFiltered for blur.

---

## Known Gotchas & Constraints

1. **Blur Performance**: ImageFiltered can be heavy on low-end Android. Test on device early.
   - Fallback: Reduce blur sigma (10px instead of 20px) if FPS drops
   - Or use `--enable-impeller` flag for better performance

2. **Dark Background**: Ensure all text has sufficient contrast (WCAG AA minimum)
   - Light text (#FFFFFF) on dark bg is safe
   - Test with accessibility color contrast checker

3. **Color Opacity**: Glass overlays use semi-transparent whites/colors
   - May look different on different phones (OLED vs LCD)
   - Test on target device

4. **Navigation**: Don't break existing bottom nav
   - Real tabs (see `lib/main.dart`'s `_bodyScreens`/`_BottomNav`): Home, Inventory, Tools (Settings), plus Wishlist and Community when their feature flags (`kWishlistEnabled`/`kCommunityEnabled`) are on — there is no separate Avatar or Den tab; the avatar/den screens are reached via buttons inside Home/Inventory, not their own nav entries
   - Just update the visual theme per screen

5. **State Persistence**: CollectionProvider loads async
   - Skeleton/loading states should use glassmorphism too
   - Don't block on data load

---

## Next Agent: Starting Point

1. **Read** `lib/screens/dashboard.dart` and `lib/theme/app_theme.dart` to understand current structure
2. **Create glassmorphic components** as reusable Widgets:
   - `GlassCard` (blur + transparency container)
   - `GradientText` (gradient text on accents)
   - `GlassStatCard` (metric display)
3. **Update Home/Dashboard screen** to use new components
4. **Replace colors & shadows** in the design system (or add glassmorphic variants)
5. **Build & test on Android** - iterate on blur, shadows, contrast
6. **Once Home works**, move to Collection & Set Detail screens

---

## Success Criteria

✅ Home screen renders with glassmorphism design
✅ Dark gradient background visible
✅ Glass cards with blur effect on Android device
✅ Gradient text on primary metrics
✅ Soft shadows, no hard borders
✅ All existing data/state flows still work
✅ Bottom nav intact, other screens unchanged
✅ APK builds & runs without crashes
✅ Text readable at any brightness (dark bg)

---

## Questions for Next Agent

If unclear:
- Check CLAUDE.md in repo root (current state doc)
- Ask about any missing design tokens or components
- Test on actual Android device early (emulator blur may not render correctly)

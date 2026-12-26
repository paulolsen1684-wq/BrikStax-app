// lib/modules/avatar/widgets/ground_accessory.dart
//
// Layout of the whole 3:2 room (DenClassicScene): where the avatar stands, and
// where the equipped item sits on the floor as its own object. The Den page's
// tall room has its own numbers, see DenRoom in den_scene.dart.
//
// Post pixel-art cutover: groundAccessoryOf() resolves state.itemId against
// the pixel catalog now (data/pixel_cosmetics.dart), not the old sprite
// catalog's ground-placement accessories, which were retired along with the
// rest of that figure system.
import 'package:flutter/material.dart';
import '../data/pixel_cosmetics.dart';
import '../models/avatar_state.dart';
import 'avatar_widget.dart';
import 'base_avatar_figure.dart';

/// Resolves the equipped item to its cosmetic entry, or null if nothing's
/// equipped. Every pixel item renders as a Den floor object this way (none
/// of them have a "held in hand" pose designed yet, see PixelAvatarWidget's
/// file header), so there's no placement-type filtering the way the old
/// sprite catalog needed.
///
/// Not for auras: AvatarWidget draws those behind the figure.
PixelCosmetic? groundAccessoryOf(AvatarState state) {
  final item = pixelCosmeticsById[state.itemId];
  return item == null || item.isAura ? null : item;
}

// ── Tunable Den placement ───────────────────────────────────────────────
//
// Two objects, both shared across every avatar/item shown in the Den (not
// per-cosmetic like PixelCosmetic.offsetX/offsetY/scale on the compositor
// itself) -- moving "the avatar" here moves every user's figure in the Den
// the same way, moving "the item" moves every equipped item the same way.
// Tuned live via DenLayoutTunerScreen (dev-only, Settings > Developer,
// same gate as PixelItemTunerScreen) and baked in here by hand afterward,
// same workflow as the per-item tuner.
//
// Base geometry these offsets/scale apply on top of:
//   avatar: size = pxd*36, left = pxd*5, top = pxd*43 - size*.99
//   item:   left = pxd*30, top = pxd*30, width = pxd*19.5, height = pxd*16.5
// (pxd = one grid unit of the Den's 72x48 room grid.)
const double _denAvatarOffsetX = 3.08, _denAvatarOffsetY = 4.57, _denAvatarScale = 1.409;
const double _denItemOffsetX = -6.36, _denItemOffsetY = -0.80, _denItemScale = 1.000;

/// Live overrides for DenLayoutTunerScreen, which clears them when it closes.
/// Never saved: values worth keeping are copied into the consts above.
class DenLayoutTuning {
  DenLayoutTuning._();
  static double? avatarOffsetX, avatarOffsetY, avatarScale;
  static double? itemOffsetX, itemOffsetY, itemScale;

  static void clear() {
    avatarOffsetX = avatarOffsetY = avatarScale = null;
    itemOffsetX = itemOffsetY = itemScale = null;
  }
}

/// The whole avatar figure's box in the Den scene: size (square) + left/top.
({double left, double top, double size}) denAvatarRect(double pxd) {
  final baseSize = pxd * 36;
  final baseLeft = pxd * 5;
  final baseTop  = pxd * 43 - baseSize * .99;

  final scale   = DenLayoutTuning.avatarScale   ?? _denAvatarScale;
  final offsetX = DenLayoutTuning.avatarOffsetX ?? _denAvatarOffsetX;
  final offsetY = DenLayoutTuning.avatarOffsetY ?? _denAvatarOffsetY;

  final size = baseSize * scale;
  return (
    left: baseLeft - (size - baseSize) / 2 + offsetX * pxd,
    top:  baseTop  - (size - baseSize) / 2 + offsetY * pxd,
    size: size,
  );
}

/// The equipped item's box in the Den scene, positioned against the
/// shelf/table in the background art independent of avatarSize -- resizing
/// the figure doesn't drag the item along with it. Old-art items are a single
/// still here; redrawn ones (dev mode) animate when [animated] is true.
Widget groundAccessoryWidget({
  required PixelCosmetic accessory,
  required double pxd,
  bool animated = false,
}) {
  final baseLeft = pxd * 30, baseTop = pxd * 30;
  final baseW = pxd * 19.5, baseH = pxd * 16.5;

  final scale   = DenLayoutTuning.itemScale   ?? _denItemScale;
  final offsetX = DenLayoutTuning.itemOffsetX ?? _denItemOffsetX;
  final offsetY = DenLayoutTuning.itemOffsetY ?? _denItemOffsetY;

  final w = baseW * scale, h = baseH * scale;

  // Redrawn art: same centre and floor line, at the figure's own pixel size.
  final redraw = BaseAvatarFigure.groundItem(accessory.id, animated: animated);
  if (redraw != null) {
    final cell = BaseAvatarFigure.cellFor(
        denAvatarRect(pxd).size * AvatarWidget.figureScale) * scale;
    final rw = redraw.size.width * cell, rh = redraw.size.height * cell;
    return Positioned(
      left: baseLeft + baseW / 2 - rw / 2 + offsetX * pxd,
      top: baseTop + (baseH + h) / 2 - rh + offsetY * pxd,
      width: rw, height: rh, child: redraw.child,
    );
  }
  return Positioned(
    left: baseLeft - (w - baseW) / 2 + offsetX * pxd,
    top:  baseTop  - (h - baseH) / 2 + offsetY * pxd,
    width: w, height: h,
    child: Image.asset(
      accessory.assetPath,
      fit: BoxFit.contain, filterQuality: FilterQuality.medium,
    ),
  );
}

// lib/modules/avatar/widgets/den_scene.dart
//
// The Den's room. DenRoom is the tall one on the Den page: every room picture
// has its shelf in the same place, so the avatar stands left of it and the
// floor item in front of it. DenClassicScene is the whole 3:2 room, used for
// the home-screen widget's picture and the layout tuner.
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../services/den_screenshot_service.dart';
import '../../../services/widget_service.dart';
import '../../../theme/app_themes.dart';
import '../../../theme/tokens.dart';
import '../data/backgrounds_art.dart' as bg_art;
import '../data/pixel_cosmetics.dart';
import '../models/avatar_state.dart';
import '../services/achievement_service.dart';
import 'avatar_widget.dart';
import 'base_avatar_figure.dart';
import 'ground_accessory.dart';
import 'pixel_avatar_widget.dart';

String _roomAsset(AvatarState s) => bg_art.denImageAsset(s.backgroundId) ??
    bg_art.denImageAsset('bg_cream')!;

/// The whole room on its 72 x 48 grid.
class DenClassicScene extends StatelessWidget {
  final AvatarState state;
  final double pxd; // one grid unit
  final bool animated;
  const DenClassicScene({super.key, required this.state, required this.pxd,
      this.animated = false});

  @override
  Widget build(BuildContext context) {
    final avatar = denAvatarRect(pxd);
    return SizedBox(width: pxd * 72, height: pxd * 48, child: Stack(children: [
      Positioned.fill(child: Image.asset(_roomAsset(state), fit: BoxFit.cover)),
      Positioned(left: avatar.left, top: avatar.top, child: AvatarWidget(
          state: state, size: avatar.size, animated: animated,
          showBackground: false, showGroundAccessory: false)),
      if (groundAccessoryOf(state) case final item?)
        groundAccessoryWidget(accessory: item, pxd: pxd, animated: animated),
    ]));
  }
}

/// The room as big as [width] x [height] allows, with things to tap.
class DenRoom extends StatelessWidget {
  final double width, height;
  final double labelTop; // where the row of buttons is
  final VoidCallback onAvatar, onSets;
  const DenRoom({super.key, required this.width, required this.height,
      required this.labelTop, required this.onAvatar, required this.onSets});

  // Shares of the picture. The bottom tenth is cut off: some pictures end in
  // a dark strip there.
  static const _aspect = 1264 / 848, _shown = .9;
  static const _avatarX = .45, _shelfX = .655, _center = .59;
  static const _feet = .165, _figure = .5, _itemFeet = .15;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: AchievementService.instance,
    builder: (_, __) {
      final state = AchievementService.instance.state;
      final h = math.max(height / _shown, width / _aspect), w = h * _aspect;
      // Shelf and avatar centered, but never cut the avatar on a narrow view.
      final left = math.min(_center * w - width / 2, _avatarX * w - h * .125)
          .clamp(0.0, w - width);
      // 168 of the figure's 182 art pixels are the standing body.
      final cell = h * _figure / 168;
      final size = cell / BaseAvatarFigure.cellFor(1); // PixelAvatarWidget's
      final unit = size / PixelAvatarWidget.canvasHeightUnits;
      final ax = _avatarX * w - left, sx = _shelfX * w - left;
      return SizedBox(width: width, height: height, child: ClipRect(
        child: Stack(children: [
          _WidgetPhoto(state),
          Positioned(left: -left, top: 0, width: w, height: h,
              child: Image.asset(_roomAsset(state), fit: BoxFit.fill,
                  gaplessPlayback: true)),
          Positioned(left: ax - 34 * cell, width: 68 * cell,
              top: h * (1 - _feet) - 7 * cell, height: 10 * cell,
              child: const DecoratedBox(decoration: ShapeDecoration(
                  shape: OvalBorder(), color: Color(0x33000000), shadows: [
                    BoxShadow(color: Color(0x33000000), blurRadius: 5)]))),
          Positioned(left: ax - 32 * unit, top: h * (1 - _feet)
                  - (PixelAvatarWidget.canvasHeightUnits + 15.2) * unit,
              child: GestureDetector(onTap: onAvatar,
                  excludeFromSemantics: true,
                  child: AvatarWidget(state: state, animated: true,
                      size: size / AvatarWidget.figureScale,
                      showBackground: false, showGroundAccessory: false))),
          Positioned(left: sx - w * .1, width: w * .2, top: h * .36,
              height: h * .42, child: GestureDetector(onTap: onSets,
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true)),
          if (groundAccessoryOf(state) case final item?)
            _item(item, sx, h * (1 - _itemFeet), cell, h / 48),
          // Up in the button row: tall hats reach a good way over the head.
          _label(ax, labelTop, 'Edit avatar',
              Icons.checkroom_rounded, onAvatar),
          _label(sx, math.max(h * .27, labelTop + 50), 'Best sets',
              Icons.inventory_2_outlined, onSets),
        ]),
      ));
    },
  );

  Widget _item(PixelCosmetic item, double x, double floor, double cell,
      double grid) {
    final art = BaseAvatarFigure.groundItem(item.id);
    // Not redrawn: the old art's box, at the same scale next to the figure.
    final size = art == null ? Size(12.3 * grid, 10.4 * grid) : art.size * cell;
    return Positioned(top: floor - size.height,
        left: math.min(x - size.width / 2, width - size.width - BrikSpace.sm),
        width: size.width, height: size.height,
        child: IgnorePointer(child: art?.child ?? Image.asset(item.assetPath,
            fit: BoxFit.contain, alignment: Alignment.bottomCenter,
            filterQuality: FilterQuality.medium)));
  }

  Widget _label(double x, double y, String text, IconData icon,
          VoidCallback onTap) =>
      Positioned(left: (x - 80).clamp(BrikSpace.sm,
              math.max(BrikSpace.sm, width - 160 - BrikSpace.sm)), top: y, width: 160,
          child: Align(alignment: x < 80 ? Alignment.centerLeft
                  : x > width - 80 ? Alignment.centerRight : Alignment.center,
              child: RoomButton(icon: icon, label: text, onTap: onTap)));
}

/// A dark pill over the room picture.
class RoomButton extends StatelessWidget {
  final IconData icon;
  final String? label;
  final String? tooltip;
  final VoidCallback onTap;
  const RoomButton({super.key, required this.icon, this.label, this.tooltip,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    return Semantics(button: true, label: label ?? tooltip,
      excludeSemantics: true, onTap: onTap,
      child: Material(
        color: bt.surface.withValues(alpha: .88),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(BrikRadius.control),
            side: BorderSide(color: bt.hairline)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 19, color: bt.tx),
            if (label != null) ...[
              const SizedBox(width: 7),
              Flexible(child: Text(label!, maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: BrikType.ui(size: 13, color: bt.tx,
                      weight: FontWeight.w600))),
            ],
          ]),
        )),
      ),
    );
  }
}

/// Photographs the whole room for the home-screen widget, once per look: a new
/// outfit or room gives it a new key, so it starts over. It sits behind the
/// big room, so nobody sees it, and goes away afterwards.
class _WidgetPhoto extends StatefulWidget {
  final AvatarState state;
  _WidgetPhoto(this.state) : super(key: ValueKey((state.backgroundId,
      state.headId, state.hatId, state.torsoId, state.legsId, state.itemId)));
  @override State<_WidgetPhoto> createState() => _WidgetPhotoState();
}

class _WidgetPhotoState extends State<_WidgetPhoto> {
  final _key = GlobalKey();
  var _done = false;
  Timer? _wait;

  @override
  void initState() {
    super.initState();
    DenScreenshotService.instance.registerDenKey(_key);
  }

  // Tickers are off while the Den is behind another tab or screen. Nothing is
  // painted then, so wait until it's back in view.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _wait?.cancel();
    if (_done || !TickerMode.valuesOf(context).enabled) return;
    // Time for the room, outfit and floor item to load, or the photo comes out
    // without them.
    _wait = Timer(const Duration(milliseconds: 1500), _shoot);
  }

  @override
  void dispose() {
    _wait?.cancel();
    super.dispose();
  }

  Future<void> _shoot() async {
    await precacheImage(AssetImage(_roomAsset(widget.state)), context);
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted || !TickerMode.valuesOf(context).enabled) return;
    final path = await DenScreenshotService.instance.captureDen();
    if (path == null) return; // the next visit tries again
    await WidgetService.instance.updateDenWidget();
    if (mounted) setState(() => _done = true);
  }

  @override
  Widget build(BuildContext context) => _done ? const SizedBox.shrink()
      : Positioned(left: 0, top: 0, child: ExcludeSemantics(
          child: IgnorePointer(child: RepaintBoundary(key: _key,
              child: DenClassicScene(pxd: 6, state: widget.state)))));
}

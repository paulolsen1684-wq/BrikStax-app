// lib/modules/avatar/widgets/brick_den.dart
//
// The Den tab: the room fills most of the screen and the tiles slide up over
// it. On a wide screen (an unfolded phone) they sit side by side.
import 'package:flutter/material.dart';
import '../../../screens/market_dashboard.dart' show MarketHeader;
import '../../../theme/app_themes.dart';
import '../../../theme/tokens.dart';
import 'avatar_editor.dart';
import 'den_scene.dart';
import 'den_share_screen.dart';
import 'den_tiles.dart';

class BrickDenScreen extends StatefulWidget {
  const BrickDenScreen({super.key});

  @override
  State<BrickDenScreen> createState() => _BrickDenScreenState();
}

class _BrickDenScreenState extends State<BrickDenScreen> {
  static const _headerHeight = 64.0, _overlap = BrikSpace.xl;
  // One per layout: while a foldable changes size, both are on the page.
  final _scroll = ScrollController(), _wideScroll = ScrollController();
  final _sets = GlobalKey();

  @override
  void dispose() {
    _scroll.dispose();
    _wideScroll.dispose();
    super.dispose();
  }

  double get _offset => _scroll.hasClients ? _scroll.offset : 0;

  void _push(Widget s) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => s));

  void _edit([EditorSlot slot = EditorSlot.hat]) =>
      _push(AvatarEditorScreen(initial: slot));

  void _showSets() {
    final box = _sets.currentContext?.findRenderObject();
    if (box is! RenderBox) return;
    final top = box.localToGlobal(Offset.zero, ancestor:
        context.findRenderObject()).dy - MediaQuery.paddingOf(context).top;
    final scroll = _wideScroll.hasClients ? _wideScroll : _scroll;
    scroll.animateTo((scroll.offset + top - _headerHeight - BrikSpace.lg)
            .clamp(0, scroll.position.maxScrollExtent),
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOutCubic);
  }

  Widget _header() => SafeArea(bottom: false, child: SizedBox(
    height: _headerHeight,
    child: Padding(padding: BrikSpace.screen, child: Row(children: [
      // Opened from outside the tabs: there's somewhere to go back to.
      if (ModalRoute.of(context)?.canPop ?? false)
        IconButton(tooltip: 'Back', padding: EdgeInsets.zero,
            icon: Icon(Icons.arrow_back_rounded, color: context.bt.tx),
            onPressed: () => Navigator.maybePop(context)),
      const Expanded(child: MarketHeader('The Den')),
    ])),
  ));

  Widget _room(double w, double h, double buttonsTop) => Stack(children: [
    DenRoom(width: w, height: h, labelTop: buttonsTop,
        onAvatar: _edit, onSets: _showSets),
    Positioned(right: BrikSpace.lg, top: buttonsTop, child: Row(children: [
      RoomButton(icon: Icons.wallpaper_rounded, label: 'Room',
          onTap: () => _edit(EditorSlot.room)),
      const SizedBox(width: BrikSpace.sm),
      RoomButton(icon: Icons.ios_share_rounded, tooltip: 'Share your Den',
          onTap: () => _push(const DenShareScreen())),
    ])),
  ]);

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.bt.surface,
    body: LayoutBuilder(builder: (_, c) =>
        c.maxWidth >= 600 ? _wide(c) : _tall(c)),
  );

  Widget _wide(BoxConstraints c) {
    final w = c.maxWidth * .47;
    return Column(children: [
      _header(),
      Expanded(child: Row(children: [
        const SizedBox(width: BrikSpace.lg),
        Expanded(flex: 47, child: LayoutBuilder(builder: (_, r) => ClipRRect(
            borderRadius: const BorderRadius.vertical(
                top: Radius.circular(BrikRadius.card)),
            child: _room(r.maxWidth.clamp(1, w), r.maxHeight, 14)))),
        Expanded(flex: 53, child: SingleChildScrollView(controller: _wideScroll,
            padding: const EdgeInsets.fromLTRB(BrikSpace.lg, 0, BrikSpace.lg,
                BrikSpace.xl),
            child: DenTiles(setsKey: _sets))),
      ])),
    ]);
  }

  Widget _tall(BoxConstraints c) {
    final bt = context.bt;
    final inset = MediaQuery.paddingOf(context).top;
    final head = inset + _headerHeight;
    final room = (c.maxHeight * .66).clamp(head + 250.0, 640.0);
    return Stack(children: [
      SingleChildScrollView(controller: _scroll, child: Stack(children: [
        Positioned(left: 0, right: 0, top: 0, height: room,
          child: AnimatedBuilder(animation: _scroll,
            // Lags behind a little, so the tiles slide over it.
            builder: (_, child) => Transform.translate(
                offset: Offset(0, _offset.clamp(0, room) * .35),
                child: child),
            child: _room(c.maxWidth, room, head + 4))),
        Column(children: [
          SizedBox(height: room - _overlap),
          Container(
            constraints: BoxConstraints(
                minHeight: c.maxHeight - room + _overlap),
            padding: const EdgeInsets.all(BrikSpace.lg),
            decoration: BoxDecoration(color: bt.surface,
                borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(_overlap))),
            child: DenTiles(setsKey: _sets),
          ),
        ]),
      ])),
      // Clear over the room, solid once the tiles reach it.
      Positioned(left: 0, right: 0, top: 0, child: AnimatedBuilder(
        animation: _scroll,
        builder: (_, child) {
          final t = ((_offset - (room - _overlap - head - 40)) / 40)
              .clamp(0.0, 1.0);
          return DecoratedBox(
            decoration: BoxDecoration(gradient: LinearGradient(
              begin: Alignment.topCenter, end: Alignment.bottomCenter,
              stops: const [0, .55, 1],
              colors: [bt.surface.withValues(alpha: .95 + .05 * t),
                bt.surface.withValues(alpha: .8 + .2 * t),
                bt.surface.withValues(alpha: t)])),
            child: child);
        },
        child: _header(),
      )),
    ]);
  }
}

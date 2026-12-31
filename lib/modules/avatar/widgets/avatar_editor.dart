// lib/modules/avatar/widgets/avatar_editor.dart
//
// Edit avatar (redesigned 2026-12-25, docs/redesign/avatar_editor_combined
// .png): the avatar with its six slots around it, a card about the chosen
// item, then what the player has and what's still to find.
//
// Tapping an item they have wears it. Tapping a missing one only tries it on:
// that lives in this screen's state and is never saved.
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/collection.dart';
import '../../../services/invite_service.dart';
import '../../../theme/app_themes.dart';
import '../../../theme/tokens.dart';
import '../../../widgets/market.dart';
import '../data/background_cosmetics.dart';
import '../data/backgrounds_art.dart' as bg_art;
import '../data/item_source.dart';
import '../data/pixel_cosmetics.dart';
import '../models/avatar_state.dart';
import '../services/achievement_service.dart';
import 'base_avatar_figure.dart';
import 'pixel_avatar_widget.dart';

enum EditorSlot {
  hat('Hat', PixelSlot.hat), top('Top', PixelSlot.torso),
  legs('Legs', PixelSlot.legs), head('Head', PixelSlot.head),
  item('Item', PixelSlot.item), room('Room', null);

  final String label;
  final PixelSlot? pixel;
  const EditorSlot(this.label, this.pixel);

  /// Hats and items can be left off; everything else is always worn.
  bool get optional => this == hat || this == item;
}

/// One item from either catalog, with what this screen shows.
class _Entry {
  final String id, name;
  final String? description, asset;
  final CosmeticRarity rarity;
  final bool secret, room;
  const _Entry(this.id, this.name, this.description, this.asset, this.rarity,
      {this.secret = false, this.room = false});

  static final _bySlot = {
    for (final s in EditorSlot.values)
      s: [
        if (s.pixel case final p?)
          for (final c in pixelCosmeticsForSlot(p))
            _Entry(c.id, BaseAvatarFigure.nameFor(c.id) ?? c.name,
                c.description, BaseAvatarFigure.thumbFor(c.id) ?? c.assetPath,
                c.rarity.asCosmeticRarity, secret: c.isSecret)
        else
          for (final c in allBackgroundCosmetics)
            _Entry(c.id, c.name, c.description, bg_art.denImageAsset(c.id),
                c.rarity, secret: c.isSecret, room: true),
      ]..sort((a, b) => a.rarity.index.compareTo(b.rarity.index)),
  };
  /// What the grid shows. Invite prizes only while they can be earned.
  static List<_Entry> of(EditorSlot slot, Set<String> owned) => [
    for (final e in _bySlot[slot]!)
      if (!inviteItemIds.contains(e.id) || owned.contains(e.id) ||
          InviteService.instance.enabled) e,
  ];
  static final _byId = {
    for (final l in _bySlot.values) for (final e in l) e.id: e,
  };
}

String? _idIn(AvatarState s, EditorSlot slot) => switch (slot) {
  EditorSlot.hat  => s.hatId,
  EditorSlot.top  => s.torsoId,
  EditorSlot.legs => s.legsId,
  EditorSlot.head => s.headId,
  EditorSlot.item => s.itemId,
  EditorSlot.room => s.backgroundId,
};

AvatarState _with(AvatarState s, EditorSlot slot, String? id) => switch (slot) {
  EditorSlot.hat  => s.copyWith(hatId: id, clearHat: id == null),
  EditorSlot.top  => s.copyWith(torsoId: id),
  EditorSlot.legs => s.copyWith(legsId: id),
  EditorSlot.head => s.copyWith(headId: id),
  EditorSlot.item => s.copyWith(itemId: id, clearItem: id == null),
  EditorSlot.room => s.copyWith(backgroundId: id),
};

class AvatarEditorScreen extends StatefulWidget {
  final EditorSlot initial;
  const AvatarEditorScreen({super.key, this.initial = EditorSlot.hat});
  @override State<AvatarEditorScreen> createState() => _EditorState();
}

class _EditorState extends State<AvatarEditorScreen> {
  final _svc = AchievementService.instance;
  final _scroll = ScrollController();
  late var _slot = widget.initial;
  Map<EditorSlot, String> _trying = const {};
  String? _secret; // a locked secret they tapped: named "???", never shown
  final _history = <(AvatarState, Map<EditorSlot, String>)>[];

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  AvatarState get _look => _trying.entries.fold(
      _svc.state, (s, e) => _with(s, e.key, e.value));

  void _change(AvatarState worn, Map<EditorSlot, String> trying) {
    _history.add((_svc.state, _trying));
    setState(() { _trying = trying; _secret = null; });
    if (!identical(worn, _svc.state)) _svc.updateState(worn);
  }

  void _undo() {
    final (worn, trying) = _history.removeLast();
    setState(() { _trying = trying; _secret = null; });
    // Only the outfit goes back: anything unlocked meanwhile stays.
    _svc.updateState(EditorSlot.values.fold(
        _svc.state, (s, slot) => _with(s, slot, _idIn(worn, slot))));
  }

  /// A random outfit from what they have. The room stays.
  void _shuffle() {
    final rng = Random();
    var s = _svc.state;
    for (final slot in EditorSlot.values) {
      if (slot == EditorSlot.room) continue;
      final own = [for (final e in _Entry._bySlot[slot]!)
        if (s.unlockedIds.contains(e.id)) e.id];
      if (own.isNotEmpty) s = _with(s, slot, own[rng.nextInt(own.length)]);
    }
    _change(s, const {});
  }

  void _pick(_Entry? e) {
    final rest = {..._trying}..remove(_slot);
    if (e == null || _svc.state.unlockedIds.contains(e.id)) {
      if (_idIn(_look, _slot) == e?.id) {
        if (_secret != null) setState(() => _secret = null);
        return;
      }
      _change(_with(_svc.state, _slot, e?.id), rest);
    } else if (e.secret) {
      setState(() => _secret = e.id);
    } else {
      // A second tap takes it off again.
      _change(_svc.state, _trying[_slot] == e.id ? rest : {...rest, _slot: e.id});
    }
  }

  void _open(EditorSlot s) {
    if (s == _slot) return;
    setState(() { _slot = s; _secret = null; });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    final col = context.watch<CollectionProvider>();
    return Scaffold(
      backgroundColor: bt.surface,
      body: Column(children: [
        MarketTopBar('Edit avatar', actions: [
          IconButton(tooltip: 'Undo',
              onPressed: _history.isEmpty ? null : _undo,
              icon: const Icon(Icons.undo_rounded),
              color: bt.tx, disabledColor: bt.tx3.withValues(alpha: .45)),
          IconButton(tooltip: 'Shuffle outfit', onPressed: _shuffle,
              icon: const Icon(Icons.shuffle_rounded), color: bt.tx),
        ]),
        Expanded(child: ListenableBuilder(
          listenable: _svc,
          builder: (context, _) => LayoutBuilder(builder: (context, box) {
            final stage = _Stage(look: _look, slot: _slot,
                trying: _trying.isNotEmpty, onSlot: _open);
            final card = Padding(
              padding: const EdgeInsets.fromLTRB(BrikSpace.lg, BrikSpace.md,
                  BrikSpace.lg, BrikSpace.sm),
              child: _card(bt, col));
            // Short screens (split screen, a phone on its side): everything
            // scrolls, or there would be no room left for the items.
            final pinned = box.maxHeight >= 600;
            return Column(children: [
              if (pinned) ...[stage, card],
              Expanded(child: CustomScrollView(controller: _scroll, slivers: [
                if (!pinned) ...[
                  SliverToBoxAdapter(child: stage),
                  SliverToBoxAdapter(child: card),
                ],
                ..._items(bt),
                SliverToBoxAdapter(child: SizedBox(
                    height: BrikSpace.xl + MediaQuery.paddingOf(context).bottom)),
              ])),
            ]);
          }),
        )),
      ]),
    );
  }

  // ── The chosen item ───────────────────────────────────────────────────────
  Widget _card(BrikStaxColors bt, CollectionProvider col) {
    final e = _Entry._byId[_secret ?? _idIn(_look, _slot)];
    final owned = e == null || _svc.state.unlockedIds.contains(e.id);
    final hidden = _secret != null;
    final missing = owned ? null
        : sourceOfMissing(e.id, col, earned: _svc.state.earnedIds);
    final from = missing?.text ?? (e == null ? null : sourceOfOwned(e.id));
    final about = hidden ? 'Nobody will tell you what this one is.'
        : e == null ? 'Tap one below to put it on.' : e.description;
    final small = BrikType.ui(size: 13, color: bt.tx2, height: 1.4);
    return Container(
      width: double.infinity,
      // Room for a progress bar, so the grid doesn't move between taps.
      constraints: BoxConstraints(
          minHeight: 48 + MediaQuery.textScalerOf(context).scale(62)),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: bt.inset(radius: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(
              hidden ? '???' : e?.name ?? 'No ${_slot.label.toLowerCase()}',
              maxLines: 2, overflow: TextOverflow.ellipsis,
              style: BrikType.ui(size: 16, color: bt.tx,
                  weight: FontWeight.w700))),
          if (e != null) ...[
            const SizedBox(width: BrikSpace.sm),
            Container(width: 8, height: 8, decoration: BoxDecoration(
                color: e.rarity.color, shape: BoxShape.circle)),
            const SizedBox(width: 6),
            Text(e.rarity.label, style: BrikType.ui(size: 13, color: bt.tx2,
                weight: FontWeight.w600)),
          ],
        ]),
        if (about != null && about.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(about, style: small),
        ],
        if (from != null) ...[
          const SizedBox(height: 7),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Text(from, style: BrikType.ui(size: 13,
                color: bt.tx, weight: FontWeight.w600, height: 1.35))),
            if (missing?.progress case final p?) ...[
              const SizedBox(width: BrikSpace.md),
              Text(p, style: BrikType.num(size: 13, color: bt.tx2)),
            ],
          ]),
        ],
        if (missing?.fraction case final f?) ...[
          const SizedBox(height: 8),
          RatioBar(f),
        ],
      ]),
    );
  }

  // ── Yours, then still to find ─────────────────────────────────────────────
  List<Widget> _items(BrikStaxColors bt) {
    final all = _Entry.of(_slot, _svc.state.unlockedIds);
    final own = _svc.state.unlockedIds;
    final yours = [for (final e in all) if (own.contains(e.id)) e];
    final find = [for (final e in all) if (!own.contains(e.id)) e];
    final worn = _idIn(_svc.state, _slot), shown = _idIn(_look, _slot);
    final chosen = _secret ?? shown;

    Widget grid(List<_Entry?> items) => SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: BrikSpace.lg),
      sliver: SliverGrid(
        gridDelegate: _slot == EditorSlot.room
            ? const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 136, childAspectRatio: 1.45,
                crossAxisSpacing: 8, mainAxisSpacing: 8)
            : const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 76,
                crossAxisSpacing: 8, mainAxisSpacing: 8),
        delegate: SliverChildBuilderDelegate(childCount: items.length, (_, i) {
          final e = items[i];
          return _Tile(entry: e,
              owned: e == null || own.contains(e.id),
              chosen: chosen == e?.id,
              worn: worn == e?.id && shown == worn,
              onTap: () => _pick(e));
        }),
      ),
    );
    Widget title(String t, String count) => SliverToBoxAdapter(child: Padding(
      padding: const EdgeInsets.fromLTRB(BrikSpace.lg, 10, BrikSpace.lg, 9),
      child: Row(children: [
        Expanded(child: Text(t, style: BrikType.ui(size: 15, color: bt.tx,
            weight: FontWeight.w700))),
        Text(count, style: BrikType.num(size: 14, color: bt.tx2)),
      ]),
    ));
    return [
      title('Yours', '${yours.length} of ${all.length}'),
      grid([if (_slot.optional) null, ...yours]),
      if (find.isNotEmpty) ...[
        title('Still to find', '${find.length}'),
        grid(find),
        SliverToBoxAdapter(child: Padding(
          padding: const EdgeInsets.fromLTRB(BrikSpace.lg, 16, BrikSpace.lg, 0),
          child: Text('Grey pieces come from trophies, bundles, events and '
              'the daily reward. Tap one to try it on.',
              textAlign: TextAlign.center,
              style: BrikType.ui(size: 13, color: bt.tx2, height: 1.4)),
        )),
      ],
    ];
  }
}

// ── The avatar and its six slots ────────────────────────────────────────────
class _Stage extends StatelessWidget {
  final AvatarState look;
  final EditorSlot slot;
  final bool trying;
  final ValueChanged<EditorSlot> onSlot;
  const _Stage({required this.look, required this.slot, required this.trying,
      required this.onSlot});

  static const _tile = 62.0;

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    final label = MediaQuery.textScalerOf(context).scale(12) * 1.35 + 5;
    final inRoom = slot == EditorSlot.room;
    final room = inRoom ? bg_art.denImageAsset(look.backgroundId) : null;

    Widget side(List<EditorSlot> slots) => Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [for (final s in slots) _slotTile(bt, s, label, inRoom)]);

    return Container(
      height: 3 * (_tile + label) + 32,
      width: double.infinity,
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: bt.hairline)),
        gradient: inRoom ? null : RadialGradient(radius: .75, colors: [
          Color.lerp(bt.surfaceElevated, bt.isDark ? const Color(0xFF5B7FAE)
              : Colors.white, bt.isDark ? .28 : .5)!,
          bt.surface,
        ]),
      ),
      child: Stack(alignment: Alignment.center, children: [
        if (room != null) Positioned.fill(child: _roomArt(room)),
        ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(BrikSpace.lg, 8, BrikSpace.lg, 10),
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            side(const [EditorSlot.hat, EditorSlot.top, EditorSlot.legs]),
            Expanded(child: _avatar(bt, inRoom)),
            side(const [EditorSlot.head, EditorSlot.item, EditorSlot.room]),
          ]),
        ),
      )]),
    );
  }

  Widget _avatar(BrikStaxColors bt, bool inRoom) {
    // The floor item takes width from the avatar, so it only joins when it's
    // the thing being chosen (or the whole room is).
    final withItem = inRoom || slot == EditorSlot.item ||
        (pixelCosmeticsById[look.itemId]?.isAura ?? false);
    return Stack(alignment: Alignment.bottomCenter, clipBehavior: Clip.none,
        children: [
      if (!inRoom)
        Positioned(bottom: 2, child: Container(
          width: 170, height: 34,
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.all(Radius.elliptical(85, 17)),
            gradient: LinearGradient(begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [bt.surfaceElevated, bt.surface]),
            border: Border.all(color: bt.hairline),
          ),
        )),
      Positioned.fill(left: 6, right: 6, bottom: 16, child: FittedBox(
        alignment: Alignment.bottomCenter,
        child: PixelAvatarWidget(
          size: 240,
          state: PixelAvatarState(headId: look.headId, hatId: look.hatId,
              torsoId: look.torsoId, legsId: look.legsId,
              itemId: withItem ? look.itemId : null),
        ),
      )),
      if (trying)
        Positioned(bottom: 0, child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: bt.primary,
              borderRadius: BorderRadius.circular(BrikRadius.badge)),
          child: Text('Trying on', style: BrikType.ui(size: 12,
              color: bt.onPrimary, weight: FontWeight.w700)),
        )),
    ]);
  }

  Widget _slotTile(BrikStaxColors bt, EditorSlot s, double label, bool onArt) {
    final on = s == slot, e = _Entry._byId[_idIn(look, s)];
    return Semantics(
      button: true, selected: on, label: '${s.label}: ${e?.name ?? 'none'}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onSlot(s),
        child: SizedBox(width: _tile, height: _tile + label, child: Column(
          children: [
            SizedBox.square(dimension: _tile, child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: on ? bt.primary : bt.hairline,
                    width: on ? 2.5 : 1),
              ),
              child: _Art(e, radius: 14),
            )),
            const Spacer(),
            // Over a room picture the label needs its own backing.
            Container(
              padding: onArt ? const EdgeInsets.symmetric(horizontal: 6) : null,
              decoration: onArt ? BoxDecoration(
                  color: bt.surface.withValues(alpha: .85),
                  borderRadius: BorderRadius.circular(6)) : null,
              child: Text(s.label, maxLines: 1, style: BrikType.ui(size: 12,
                  color: on && bt.isDark ? bt.primary : on ? bt.tx : bt.tx2,
                  weight: on ? FontWeight.w700 : FontWeight.w600)),
            ),
          ],
        )),
      ),
    );
  }
}

// ── One item in the grid ────────────────────────────────────────────────────
class _Tile extends StatelessWidget {
  final _Entry? entry; // null = wear nothing here
  final bool owned, chosen, worn;
  final VoidCallback onTap;
  const _Tile({required this.entry, required this.owned, required this.chosen,
      required this.worn, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final bt = context.bt, e = entry;
    final secret = !owned && e!.secret;
    // A missing item shows its colors only while it's being tried on.
    final grey = !owned && !chosen;
    return Semantics(
      button: true, selected: chosen,
      label: e == null ? 'None' : secret ? 'Secret item, not found yet'
          : owned ? e.name : '${e.name}, not found yet',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(BrikRadius.control),
            border: Border.all(
                color: chosen ? bt.primary : grey || e == null ? bt.hairline
                    : Color.lerp(bt.hairline, e.rarity.color, .4)!,
                width: chosen ? 2.5 : 1),
          ),
          child: Stack(fit: StackFit.expand, children: [
            if (secret)
              Center(child: Icon(Icons.auto_awesome, color: bt.tx3, size: 24))
            else
              _Art(e, grey: grey),
            if (worn)
              Positioned(top: 5, right: 5, child: Container(
                width: 18, height: 18,
                decoration: BoxDecoration(color: bt.primary,
                    shape: BoxShape.circle),
                child: Icon(Icons.check_rounded, size: 14, color: bt.onPrimary),
              )),
            if (!owned && !secret)
              Positioned(bottom: 4, right: 4,
                  child: Icon(Icons.lock_rounded, size: 14, color: bt.tx2)),
          ]),
        ),
      ),
    );
  }
}

/// A room picture. The files are 1264 wide, so small copies pass a
/// [cacheWidth].
Widget _roomArt(String asset, {int? cacheWidth}) =>
    Image.asset(asset, fit: BoxFit.cover, cacheWidth: cacheWidth);

/// An item's picture on its rarity glow; [grey] = its outline only.
class _Art extends StatelessWidget {
  final _Entry? e;
  final bool grey;
  final double radius;
  const _Art(this.e, {this.grey = false, this.radius = BrikRadius.control});

  @override
  Widget build(BuildContext context) {
    final bt = context.bt, e = this.e, asset = e?.asset;
    Widget? art;
    if (e == null) {
      art = Center(child: Text('None', style: BrikType.ui(size: 12,
          color: bt.tx2, weight: FontWeight.w600)));
    } else if (e.room) {
      art = _roomArt(asset!, cacheWidth: 400);
      if (grey) {
        art = Opacity(opacity: .3, child: ColorFiltered(
            colorFilter: const ColorFilter.mode(
                Colors.grey, BlendMode.saturation), child: art));
      }
    } else {
      art = Padding(padding: const EdgeInsets.all(8), child: Image.asset(asset!,
          fit: BoxFit.contain, filterQuality: FilterQuality.medium,
          color: grey ? bt.tx3.withValues(alpha: .38) : null,
          colorBlendMode: grey ? BlendMode.srcIn : null));
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bt.cardBg,
          gradient: grey || e == null ? null : RadialGradient(radius: .75,
              colors: [Color.lerp(bt.surfaceElevated, e.rarity.color, .22)!,
                bt.cardBg]),
        ),
        child: SizedBox.expand(child: art),
      ),
    );
  }
}

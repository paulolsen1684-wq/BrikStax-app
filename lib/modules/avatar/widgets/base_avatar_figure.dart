// lib/modules/avatar/widgets/base_avatar_figure.dart
//
// The from-scratch avatar art (2026-12-19), shown to everyone since 2.5.0.
//
// Every layer in assets/avatar_base/ is a full 96x182 canvas with the item
// already in position (exported by tools/avatar_base/export_layers.js), so
// rendering is just a stack: no per-item offset, scale or z-order.
//
// Every head, hat, top and pants in the catalog is redrawn. `of` returns null
// for an id missing from `_art` (a newly added item), and PixelAvatarWidget
// then draws the old art for the WHOLE figure, so add new items here too.
// Most ground items still use the old art.
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show Ticker;
import 'pixel_avatar_widget.dart';

class BaseAvatarFigure extends StatelessWidget {
  static const double canvasW = 96, canvasH = 182;
  static const _dir = 'assets/avatar_base';

  static const _art = {
    'px_head_01': 'head_01',
    'px_torso_graysweater': 'torso_sweater',
    'px_torso_yellowjacket': 'torso_yellow',
    'px_torso_knightarmor': 'torso_knight',
    'px_torso_piratecoat': 'torso_pirate',
    'px_torso_wizardstarrobe': 'torso_wizard',
    'px_torso_cityworkervest': 'torso_worker',
    'px_torso_plaid': 'torso_plaid',
    'px_torso_redvest': 'torso_redvest',
    'px_torso_overalls': 'torso_overalls',
    'px_torso_builderutility': 'torso_builder',
    'px_torso_campfiresweater': 'torso_campfire',
    'px_torso_cyclistjersey': 'torso_cyclist',
    'px_torso_fishermanoilskin': 'torso_fisherman',
    'px_legs_redpants': 'legs_red',
    'px_legs_graysweats': 'legs_sweats',
    'px_legs_weekenddenim2': 'legs_denim',
    'px_legs_campfire': 'legs_campfire',
    'px_legs_cyclistshorts': 'legs_cyclist',
    'px_legs_fishermanwaders': 'legs_waders',
    'px_torso_legendarychrome': 'torso_chrome',
    'px_legs_bluejeans': 'legs_jeans',
    'px_legs_knightgreaves': 'legs_greaves',
    'px_legs_piratecrew': 'legs_striped',
    'px_legs_wizardstar': 'legs_wizard',
    'px_legs_cityworker': 'legs_worker',
    'px_legs_greenshorts': 'legs_shorts',
    'px_hat_piratetricorn': 'hat_tricorn',
    'px_hat_wizardstar': 'hat_wizard',
    'px_hat_cityhardhat': 'hat_hardhat',
    'px_hat_safari': 'hat_safari',
    'px_hat_legendarychrome': 'hat_chrome',
    'px_item_legendarychrome': 'item_chrometrophy',
    'px_item_secretshuttle': 'item_rocket',
    'px_item_secretxwing': 'item_starfighter',
    'px_hat_redcap': 'hat_redcap',
    'px_hat_bucket': 'hat_bucket',
    'px_hat_hardhat': 'hat_yellowhard',
    'px_hat_beanie': 'hat_beanie',
    'px_hat_cyclisthelmet': 'hat_bikehelmet',
    'px_hat_fishermanbucket': 'hat_fisherbucket',
    'px_head_02': 'head_02',
    'px_hat_skyfargoggle': 'hat_goggle',
    'px_hat_gardensun': 'hat_sunhat',
    'px_hat_sandstonewrap': 'hat_wrap',
    'px_hat_harborwatch': 'hat_diver',
    'px_hat_tidepoolhood': 'hat_hood',
    'px_hat_bakercap': 'hat_chef',
    'px_hat_junglepith': 'hat_pith',
    'px_hat_lighthousecap': 'hat_captain',
    'px_hat_piratebandana': 'hat_bandana',
    'px_hat_icetrooper': 'hat_frost',
    'px_hat_spacemanhelmet': 'hat_space',
    'px_torso_sandstonetunic': 'torso_tunic',
    'px_torso_tidepoolvest': 'torso_tidevest',
    'px_torso_harborwatchsuit': 'torso_harbor',
    'px_torso_snowtrekkerparka': 'torso_snowtee',
    'px_torso_porchcardigan': 'torso_cardigan',
    'px_torso_bakerapron': 'torso_baker',
    'px_torso_mailcarrieruniform': 'torso_mail',
    'px_torso_lighthousecoat': 'torso_keeper',
    'px_torso_gardenoveralls': 'torso_garden',
    'px_torso_piratecrewshirt': 'torso_crewshirt',
    'px_torso_junglevest': 'torso_jungle',
    'px_torso_icetroopersuit': 'torso_frost',
    'px_torso_quest_cloak': 'torso_cloak',
    'px_torso_quest_brickcon': 'torso_brickcon',
    'px_torso_quest_genconshirt': 'torso_contee',
    'px_torso_quest_genconshirt_alt': 'torso_conteebrick',
    'px_legs_harborwatch': 'legs_harbor',
    'px_legs_junglecargo': 'legs_jungle',
    'px_legs_sandstone': 'legs_sandstone',
    'px_legs_tidepool': 'legs_tidepool',
    'px_legs_snowtrekker': 'legs_snow',
    'px_legs_porchslacks': 'legs_slacks',
    'px_legs_bakertrousers': 'legs_baker',
    'px_legs_mailcarrier': 'legs_mail',
    'px_legs_spaceman': 'legs_space',
    'px_legs_emberbattle': 'legs_ember',
    'px_legs_frontierscout': 'legs_scout',
    'px_legs_icetrooper': 'legs_frost',
    'px_hat_neon': 'hat_neon',
    'px_torso_neon': 'torso_neon',
    'px_legs_neon': 'legs_neon',
    'px_item_arcade': 'item_arcade',
    'px_hat_storm': 'hat_storm',
    'px_torso_storm': 'torso_storm',
    'px_legs_storm': 'legs_storm',
    'px_item_stormjar': 'item_stormjar',
    'px_hat_party': 'hat_party',
    'px_torso_party': 'torso_party',
    'px_legs_party': 'legs_party',
    'px_item_snowglobe': 'item_snowglobe',
    'px_item_fireworks': 'item_fireworks',
  };

  // Canvas row above which the head is hidden, so hair can't poke out
  // around a hat. Printed by the export script. Full helmets and hoods have
  // no entry: they cover the whole head and leave a window for the face.
  static const _hatCap = {
    'px_hat_piratetricorn': 43.0,
    'px_hat_wizardstar': 47.0,
    'px_hat_cityhardhat': 47.0,
    'px_hat_safari': 49.0,
    'px_hat_legendarychrome': 47.0,
    'px_hat_redcap': 46.0,
    'px_hat_bucket': 46.0,
    'px_hat_hardhat': 47.0,
    'px_hat_beanie': 45.0,
    'px_hat_cyclisthelmet': 47.0,
    'px_hat_fishermanbucket': 46.0,
    'px_hat_skyfargoggle': 47.0,
    'px_hat_gardensun': 47.0,
    'px_hat_sandstonewrap': 47.0,
    'px_hat_bakercap': 47.0,
    'px_hat_junglepith': 47.0,
    'px_hat_lighthousecap': 46.0,
    'px_hat_piratebandana': 47.0,
  };

  /// Art exported as numbered frames (tools/avatar_base/animated.js).
  /// name -> frame count. The last frame is the resting pose.
  static const _animated = {
    'hat_chrome': 16, 'torso_chrome': 16, 'item_chrometrophy': 16,
    'item_rocket': 56, 'item_starfighter': 40,
    'hat_neon': 32, 'torso_neon': 32, 'legs_neon': 32, 'item_arcade': 32,
    'hat_storm': 32, 'torso_storm': 32, 'legs_storm': 32, 'item_stormjar': 32,
    'item_snowglobe': 16, 'item_fireworks': 16,
  };

  /// Ground items' own canvas, in the same pixels as the figure.
  static const _itemSize = {
    'item_chrometrophy': Size(50, 64),
    'item_rocket': Size(52, 204),
    'item_starfighter': Size(70, 76),
    'item_arcade': Size(58, 106),
    'item_stormjar': Size(50, 66),
    'item_snowglobe': Size(50, 54),
    'item_fireworks': Size(60, 150),
  };

  final bool animated;
  final List<String> layers; // back to front: legs, torso, head, [hat]
  final double headCap;
  const BaseAvatarFigure._(this.layers, this.headCap, this.animated);

  static BaseAvatarFigure? of({String? headId, String? hatId,
      String? torsoId, String? legsId, bool animated = true}) {
    final ids = [legsId, torsoId, headId, if (hatId != null) hatId];
    final art = [for (final id in ids) _art[id]];
    if (art.contains(null)) return null;
    return BaseAvatarFigure._(art.cast<String>(), _hatCap[hatId] ?? 0, animated);
  }

  /// Wardrobe picture for a redrawn item; null = use the catalog's own.
  static String? thumbFor(String id) {
    // The event items keep their old art, but its wide empty margins make a
    // tiny icon, so they have cropped ones.
    final name = _art[id] ?? (id.startsWith('px_item_quest_')
        ? id.replaceFirst('px_', '') : null);
    return name == null ? null : '$_dir/thumb_$name.png';
  }

  /// New name for an item whose redraw is a different design; null = use the
  /// catalog's. Same id, so anyone who unlocked the old one keeps it.
  static String? nameFor(String id) => _names[id];

  static const _names = {
    'px_item_secretxwing': 'Comet Skimmer',
    'px_hat_icetrooper': 'Frostguard Hood',
    'px_torso_icetroopersuit': 'Frostguard Parka',
    'px_legs_icetrooper': 'Frostguard Trousers',
  };

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: canvasW / canvasH,
        child: Stack(fit: StackFit.expand, children: [
          for (var i = 0; i < layers.length; i++)
            if (i == 2 && headCap > 0)
              ClipRect(clipper: _Below(headCap / canvasH), child: _img(layers[i]))
            else
              _img(layers[i]),
        ]),
      );

  Widget _img(String name) => _layer(name, animated);

  static Widget _layer(String name, bool animated) =>
      _animated.containsKey(name)
          ? _FrameLayer('$_dir/$name', frames: _animated[name]!,
              playing: animated)
          : Image.asset('$_dir/$name.png', fit: BoxFit.fill,
              filterQuality: FilterQuality.medium, gaplessPlayback: true);

  /// Redrawn ground item and its canvas size in figure pixels, or null when
  /// it isn't redrawn.
  static ({Widget child, Size size})? groundItem(String? id,
      {bool animated = true}) {
    final name = _art[id];
    final size = _itemSize[name];
    return name == null || size == null
        ? null : (child: _layer(name, animated), size: size);
  }

  /// Screen size of one art pixel for a PixelAvatarWidget of [size].
  static double cellFor(double size) =>
      size / PixelAvatarWidget.canvasHeightUnits * 117.5 / canvasH;
}

class _Below extends CustomClipper<Rect> {
  final double fraction;
  const _Below(this.fraction);

  @override
  Rect getClip(Size s) =>
      Rect.fromLTRB(0, s.height * fraction, s.width, s.height);

  @override
  bool shouldReclip(_Below old) => old.fraction != fraction;
}

/// Plays name_f00.png, name_f01.png, … The frame comes from the wall clock, not a
/// per-widget controller, so separate pieces (helmet, jacket, trophy) stay in
/// step and the shine crosses the whole outfit as one reflection.
class _FrameLayer extends StatefulWidget {
  final String path;
  final int frames;
  final bool playing;
  const _FrameLayer(this.path, {required this.frames, required this.playing});
  @override State<_FrameLayer> createState() => _FrameLayerState();
}

class _FrameLayerState extends State<_FrameLayer>
    with SingleTickerProviderStateMixin {
  static const _frameMs = 110;
  int get _frames => widget.frames;
  late final Ticker _ticker = createTicker((_) => _sync());
  late int _frame = _frames - 1;

  String _asset(int i) =>
      '${widget.path}_f${i.toString().padLeft(2, '0')}.png';

  void _sync() {
    final i = DateTime.now().millisecondsSinceEpoch ~/ _frameMs % _frames;
    if (i != _frame) setState(() => _frame = i);
  }

  void _apply() {
    if (_frame >= _frames) _frame = _frames - 1;
    if (widget.playing && !_ticker.isActive) _ticker.start();
    if (!widget.playing) {
      _ticker.stop();
      _frame = _frames - 1;
    }
  }

  @override
  void initState() {
    super.initState();
    _apply();
  }

  void _precache() {
    if (!widget.playing) return;
    for (var i = 0; i < _frames; i++) {
      precacheImage(AssetImage(_asset(i)), context);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _precache();
  }

  @override
  void didUpdateWidget(_FrameLayer old) {
    super.didUpdateWidget(old);
    if (old.path != widget.path) _precache();
    _apply();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Image.asset(_asset(_frame),
      fit: BoxFit.fill, filterQuality: FilterQuality.medium,
      gaplessPlayback: true);
}

// lib/modules/avatar/widgets/base_avatar_figure.dart
//
// Preview of the from-scratch avatar art (2026-12-19). DEV MODE ONLY.
//
// Every layer in assets/avatar_base/ is a full 96x182 canvas with the item
// already in position (exported by tools/avatar_base/export_layers.js), so
// rendering is just a stack: no per-item offset, scale or z-order.
//
// Only some of the catalog is redrawn so far. `layersFor` returns null when
// anything equipped is missing, and PixelAvatarWidget then draws the old art
// for the WHOLE figure rather than mixing the two styles.
import 'package:flutter/material.dart';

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
  };

  // Canvas row above which the head is hidden, so hair can't poke out
  // around a hat. Printed by the export script.
  static const _hatCap = {
    'px_hat_piratetricorn': 43.0,
    'px_hat_wizardstar': 47.0,
    'px_hat_cityhardhat': 47.0,
    'px_hat_safari': 49.0,
  };

  final List<String> layers; // back to front: legs, torso, head, [hat]
  final double headCap;
  const BaseAvatarFigure._(this.layers, this.headCap);

  static BaseAvatarFigure? of({String? headId, String? hatId,
      String? torsoId, String? legsId}) {
    final ids = [legsId, torsoId, headId, if (hatId != null) hatId];
    final art = [for (final id in ids) _art[id]];
    if (art.contains(null)) return null;
    return BaseAvatarFigure._(art.cast<String>(), _hatCap[hatId] ?? 0);
  }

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

  Widget _img(String name) => Image.asset('$_dir/$name.png',
      fit: BoxFit.fill, filterQuality: FilterQuality.medium,
      gaplessPlayback: true);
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

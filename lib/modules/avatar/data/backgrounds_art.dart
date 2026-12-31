// lib/modules/avatar/data/backgrounds_art.dart
// The rooms: a color set each (behind the avatar badge, and on share cards
// while the picture loads) and a picture, assets/avatar/dens/<id>.png.

import 'package:flutter/material.dart';

class BgPalette {
  final Color avatarBg;   // avatar circle fill
  final Color denWall;    // den back wall
  final Color denFloor;   // den floor
  const BgPalette(this.avatarBg, this.denWall, this.denFloor);
}

const Map<String, BgPalette> bgPalettes = {
  'bg_cream':       BgPalette(Color(0xFF1a1a2e), Color(0xFFF5F0E6), Color(0xFFE8DCC8)),
  'bg_skyline':      BgPalette(Color(0xFF102A43), Color(0xFF1B3A57), Color(0xFF0D2036)),
  'bg_garage':       BgPalette(Color(0xFF1C1C1C), Color(0xFF2A2A2A), Color(0xFF171717)),
  'bg_backyard':     BgPalette(Color(0xFF173B1E), Color(0xFF1F4D28), Color(0xFF123317)),
  'bg_track':        BgPalette(Color(0xFF2B1B10), Color(0xFF3A2416), Color(0xFF1F140C)),
  'bg_greenhouse':   BgPalette(Color(0xFF0E2620), Color(0xFF15382F), Color(0xFF0A1D18)),
  'bg_workshop':     BgPalette(Color(0xFF2E1F14), Color(0xFF3D2A1B), Color(0xFF20150D)),
  'bg_reef':         BgPalette(Color(0xFF062330), Color(0xFF0A3244), Color(0xFF041A24)),
  'bg_snowfield':    BgPalette(Color(0xFF1C2A33), Color(0xFF2C4356), Color(0xFF16232C)),
  'bg_graveyard':    BgPalette(Color(0xFF0E1518), Color(0xFF17211F), Color(0xFF090E10)),
  'bg_spacestation': BgPalette(Color(0xFF0d1b0d), Color(0xFF12261F), Color(0xFF081109)),
  'bg_castlehall':   BgPalette(Color(0xFF1A0E08), Color(0xFF2A180C), Color(0xFF120A05)),
  'bg_volcano':      BgPalette(Color(0xFF1C1A16), Color(0xFF2E1F14), Color(0xFF120D08)),
  'bg_shadowrealm':  BgPalette(Color(0xFF12181C), Color(0xFF1D262C), Color(0xFF0A0E10)),
  'bg_prismvoid':    BgPalette(Color(0xFF0A0E20), Color(0xFF12163A), Color(0xFF060814)),

  // Wave 2
  'bg_meadow':         BgPalette(Color(0xFF1B4D2E), Color(0xFF255C39), Color(0xFF123420)),
  'bg_pier':           BgPalette(Color(0xFF0D3B4F), Color(0xFF154C63), Color(0xFF082733)),
  'bg_attic':          BgPalette(Color(0xFF2E1F14), Color(0xFF3D2A1B), Color(0xFF20150D)),
  'bg_carnival':       BgPalette(Color(0xFF4A0E2E), Color(0xFF5C1638), Color(0xFF2E081C)),
  'bg_desertdunes':    BgPalette(Color(0xFF6B4A2A), Color(0xFF7D5A38), Color(0xFF4A331C)),
  'bg_sunfadedroom':   BgPalette(Color(0xFF4A3F2E), Color(0xFF5C4E3A), Color(0xFF332A1E)),
  'bg_clocktower':     BgPalette(Color(0xFF2A2018), Color(0xFF3A2C20), Color(0xFF1A130D)),
  'bg_mosswood':       BgPalette(Color(0xFF16281A), Color(0xFF1E3624), Color(0xFF0D1A10)),
  'bg_huntinglodge':   BgPalette(Color(0xFF2E1B12), Color(0xFF3D2518), Color(0xFF1C110A)),
  'bg_palecrypt':      BgPalette(Color(0xFF2A2A2E), Color(0xFF38383E), Color(0xFF1A1A1E)),
  'bg_sandstonetemple':BgPalette(Color(0xFF4A3A22), Color(0xFF5C4A2E), Color(0xFF332614)),
  'bg_jadejungle':      BgPalette(Color(0xFF0E2E18), Color(0xFF163C22), Color(0xFF081C0E)),
  'bg_glaciercave':    BgPalette(Color(0xFF0E2A3A), Color(0xFF163A4E), Color(0xFF081A26)),
  'bg_wraithmanor':    BgPalette(Color(0xFF1E1428), Color(0xFF2A1C38), Color(0xFF120C1A)),
  'bg_novaskies':      BgPalette(Color(0xFF0A0E20), Color(0xFF12163A), Color(0xFF060814)),

  // Wave 3 — inspired by the accessory expansion
  'bg_azurearena':       BgPalette(Color(0xFF0D2B3E), Color(0xFF15405A), Color(0xFF081A26)),
  'bg_verdantgrove':     BgPalette(Color(0xFF163420), Color(0xFF1F4A2C), Color(0xFF0D2015)),
  'bg_emberpit':         BgPalette(Color(0xFF3A1810), Color(0xFF4E2416), Color(0xFF240E08)),
  'bg_twilightring':     BgPalette(Color(0xFF2A123A), Color(0xFF3A1A4E), Color(0xFF180A22)),
  'bg_twinspires':       BgPalette(Color(0xFF2E2A1C), Color(0xFF3E3626), Color(0xFF1C1810)),
  'bg_prismcolosseum':   BgPalette(Color(0xFF1A1A2E), Color(0xFF24243E), Color(0xFF10101C)),

  'bg_fishingdock':      BgPalette(Color(0xFF163040), Color(0xFF204458), Color(0xFF0C1E28)),
  'bg_tackleshed':       BgPalette(Color(0xFF2E2216), Color(0xFF3E3020), Color(0xFF1C140C)),
  'bg_trophypier':       BgPalette(Color(0xFF123840), Color(0xFF1A4C56), Color(0xFF0A2226)),

  'bg_sortingroom':      BgPalette(Color(0xFF3A2E1E), Color(0xFF4E3E2A), Color(0xFF241A10)),
  'bg_workbench':        BgPalette(Color(0xFF2E2418), Color(0xFF3E3222), Color(0xFF1C160E)),
  'bg_inspectiondesk':   BgPalette(Color(0xFF3A2E18), Color(0xFF4E3E22), Color(0xFF241A0E)),
  'bg_goldenhall':       BgPalette(Color(0xFF1A1408), Color(0xFF2E2410), Color(0xFF100C04)),

  'bg_wizardsstudy':     BgPalette(Color(0xFF1E1430), Color(0xFF2A1E42), Color(0xFF120C1E)),
  'bg_enchantersalcove': BgPalette(Color(0xFF241638), Color(0xFF32204C), Color(0xFF160E20)),
  'bg_runechamber':      BgPalette(Color(0xFF160E20), Color(0xFF20142E), Color(0xFF0C0814)),

  'bg_observatory':      BgPalette(Color(0xFF0A0E22), Color(0xFF12183A), Color(0xFF060A16)),
  'bg_maproom':          BgPalette(Color(0xFF3A3018), Color(0xFF4E4222), Color(0xFF241E0E)),
  'bg_meteorcrater':     BgPalette(Color(0xFF241C14), Color(0xFF34281A), Color(0xFF140F0A)),

  'bg_bathtime':         BgPalette(Color(0xFF163038), Color(0xFF20434C), Color(0xFF0C1E22)),
  'bg_coffeenook':       BgPalette(Color(0xFF2E2016), Color(0xFF3E2C1E), Color(0xFF1C130C)),
  'bg_displaycase':      BgPalette(Color(0xFF1E262E), Color(0xFF2A343E), Color(0xFF10161C)),
  'bg_clubhouse':        BgPalette(Color(0xFF3A2414), Color(0xFF4E321C), Color(0xFF24160C)),
};

/// The room's picture, or null for an id that isn't a room. Every room has
/// one (test/avatar_editor_test.dart checks).
String? denImageAsset(String? bgId) =>
    bgPalettes.containsKey(bgId) ? 'assets/avatar/dens/$bgId.png' : null;

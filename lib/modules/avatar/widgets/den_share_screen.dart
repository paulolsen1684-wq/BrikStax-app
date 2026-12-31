// lib/modules/avatar/widgets/den_share_screen.dart — shares the Den.
// Cards: widgets/share/den_card.dart.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/collection.dart';
import '../../../widgets/share/den_card.dart';
import '../../../widgets/share/share_studio.dart';
import '../../../services/constants.dart';
import '../data/backgrounds_art.dart' show denImageAsset;
import '../services/achievement_service.dart';

class DenShareScreen extends StatefulWidget {
  const DenShareScreen({super.key});
  @override State<DenShareScreen> createState() => _DenShareScreenState();
}

class _DenShareScreenState extends State<DenShareScreen> {
  bool _ready = false;

  // The room must be decoded before it can be captured.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final art = denImageAsset(AchievementService.instance.state.backgroundId);
    if (_ready) return;
    (art == null ? Future<void>.value()
            : precacheImage(AssetImage(art), context))
        .whenComplete(() { if (mounted) setState(() => _ready = true); });
  }

  @override
  Widget build(BuildContext context) {
    final col = context.watch<CollectionProvider>();
    return ShareStudio(
      title: 'Share your Den',
      text: 'My LEGO Den, built with BrikStax 🧱\n$kSiteUrl',
      fileName: 'brikstax_den.png',
      styles: [for (final s in DenCardStyle.values) s.label],
      hasDollars: (i) => DenCardStyle.values[i] == DenCardStyle.stats,
      allowPhoto: false,
      ready: _ready,
      card: (i, o) => DenShareCard(style: DenCardStyle.values[i], col: col,
          options: o),
    );
  }
}

// lib/screens/market_set_share.dart — "Share set". Cards: set_cards.dart.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/lego_set.dart';
import '../providers/collection.dart';
import '../services/api.dart';
import '../widgets/set_image.dart';
import '../services/constants.dart';
import '../widgets/share/set_cards.dart';
import '../widgets/share/share_studio.dart';

class MarketSetShare extends StatefulWidget {
  final LegoSet set;
  const MarketSetShare({super.key, required this.set});
  @override State<MarketSetShare> createState() => _MarketSetShareState();
}

class _MarketSetShareState extends State<MarketSetShare> {
  late LegoSet _set = widget.set;
  SetArt? _art;
  bool _artLoading = true; // sharing waits, so no card goes out half drawn

  @override
  void initState() {
    super.initState();
    _loadArt();
    _loadRetirement();
  }

  @override
  void dispose() {
    _art?.dispose();
    super.dispose();
  }

  Future<void> _loadArt() async {
    SetArt? art;
    final url = _set.imageUrl;
    if (url != null && url.isNotEmpty) {
      try {
        art = await SetArt.load(url).timeout(const Duration(seconds: 15));
      } catch (_) {} // the cards still work without a picture
    }
    if (!mounted) {
      art?.dispose();
      return;
    }
    setState(() {
      _art = art;
      _artLoading = false;
    });
  }

  /// Imported sets often have no retirement date. Looked up once, then saved
  /// with the set. Sharing doesn't wait for it.
  Future<void> _loadRetirement() async {
    if (_set.isRetired || _set.exitDate != null) return;
    final exit = (await Api.instance.fetchSetDetails(_set.num))?.exitDate;
    if (exit == null || !mounted) return;
    setState(() => _set = _set.copyWith(exitDate: exit));
    final col = context.read<CollectionProvider>();
    final saved = col.sets.where((s) => s.id == _set.id).firstOrNull;
    if (saved != null) await col.update(saved.copyWith(exitDate: exit));
  }

  @override
  Widget build(BuildContext context) {
    final s = _set;
    return ShareStudio(
      title: 'Share set',
      text: 'My ${s.name}, tracked with BrikStax 🧱\n${setPageUrl(s.num)}',
      fileName: 'brikstax_set.png',
      styles: [for (final v in SetCardStyle.values) v.label],
      hasDollars: (_) => s.effectivePaid != null || s.ebayAvg != null,
      ready: !_artLoading,
      warning: s.roi != null && s.ebayAvgIsFallback
          ? 'Gain uses the ${s.status == 'sealed' ? 'Opened' : 'Sealed'} price'
          : null,
      card: (i, o) => SetShareCard(style: SetCardStyle.values[i],
          format: o.format, set: s, showDollars: o.dollars,
          art: _art, photo: o.photo),
    );
  }
}

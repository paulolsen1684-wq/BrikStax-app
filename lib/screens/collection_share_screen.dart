// lib/screens/collection_share_screen.dart — shares the whole collection, or
// just what Inventory is filtered to. Card: collection_card.dart.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/lego_set.dart';
import '../providers/collection.dart';
import '../services/constants.dart';
import '../widgets/share/collection_card.dart';
import '../widgets/share/share_studio.dart';

class CollectionShareScreen extends StatelessWidget {
  final List<LegoSet>? scopedSets;
  final String? scopedLabel;
  const CollectionShareScreen({super.key, this.scopedSets, this.scopedLabel});

  @override
  Widget build(BuildContext context) {
    final sets = scopedSets ?? context.watch<CollectionProvider>().sets;
    return ShareStudio(
      title: scopedLabel == null ? 'Share collection' : 'Share $scopedLabel',
      text: 'My LEGO collection, tracked with BrikStax 🧱\n$kSiteUrl',
      fileName: 'brikstax_collection.png',
      styles: const ['Collection'],
      hasDollars: (_) => sets.any((s) => s.ebayAvg != null),
      card: (_, o) => CollectionShareCard(sets: sets, label: scopedLabel,
          options: o),
    );
  }
}

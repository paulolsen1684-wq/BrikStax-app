// lib/modules/avatar/widgets/near_miss_card.dart
//
// Dashboard card for the closest unfinished goal ("2 sets from Sealed Vault").
// Renders nothing when nothing is close. Opens Hidden Themes.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/collection.dart';
import '../../../theme/app_themes.dart';
import '../../../theme/tokens.dart';
import '../services/near_miss.dart';
import 'hidden_themes_screen.dart';

class NearMissCard extends StatelessWidget {
  const NearMissCard({super.key});

  @override
  Widget build(BuildContext context) {
    final nm = NearMissEngine.instance.top(context.watch<CollectionProvider>());
    if (nm == null) return const SizedBox.shrink();
    final bt = context.bt;
    return Padding(
      padding: const EdgeInsets.only(bottom: BrikSpace.md),
      child: Material(type: MaterialType.transparency, child: InkWell(
        borderRadius: BorderRadius.circular(BrikRadius.card),
        onTap: () => Navigator.push(context, MaterialPageRoute(
            builder: (_) => const HiddenThemesScreen())),
        child: Ink(
          padding: const EdgeInsets.all(BrikSpace.lg),
          decoration: bt.card(),
          child: Row(children: [
            Text(nm.emoji, style: const TextStyle(fontSize: 26)),
            const SizedBox(width: BrikSpace.md),
            Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${nm.remaining} ${nm.unit} from ${nm.title}',
                  maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: BrikType.num(size: 15, color: bt.tx,
                      weight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(nm.rewardName != null
                      ? '${nm.detail}, unlocks ${nm.rewardName}' : nm.detail,
                  maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: BrikType.ui(size: 13, color: bt.tx2)),
              const SizedBox(height: BrikSpace.sm),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                    value: nm.progress, minHeight: 6, color: bt.primary,
                    backgroundColor: bt.surface3),
              ),
            ])),
            const SizedBox(width: BrikSpace.sm),
            Icon(Icons.chevron_right_rounded, color: bt.tx2, size: 22),
          ]),
        ),
      )),
    );
  }
}

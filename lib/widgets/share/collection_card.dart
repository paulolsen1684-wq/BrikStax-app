// lib/widgets/share/collection_card.dart — share card for the collection, or
// for whatever Inventory is filtered to (mockup D). Drawn on the 360-wide
// canvas of share_studio.dart, in fixed Market colors.
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../models/lego_set.dart';
import '../../modules/avatar/services/achievement_service.dart';
import '../../modules/avatar/widgets/pixel_avatar_widget.dart';
import '../../screens/market_dashboard.dart' show fmtCount, fmtMoney;
import '../../theme/app_themes.dart';
import '../../theme/tokens.dart';
import 'photo_backdrop.dart';
import 'set_cards.dart' show ShareBrand, SharePhoto;
import 'share_studio.dart';

const _c = BrikColors.slate;

class CollectionShareCard extends StatelessWidget {
  final List<LegoSet> sets;
  final String? label; // null = everything; otherwise "My Star Wars" etc.
  final ShareOptions options;
  const CollectionShareCard({super.key, required this.sets, this.label,
      required this.options});

  double get _market => sets.fold(0, (a, s) => a + (s.ebayAvg ?? 0) * s.qty);
  double get _paid =>
      sets.fold(0, (a, s) => a + (s.effectivePaid ?? s.paid ?? 0) * s.qty);
  double? get _roi => _paid == 0 || _market == 0
      ? null : (_market - _paid) / _paid * 100;

  Map<String, int> get _themeCount {
    final count = <String, int>{};
    for (final s in sets) {
      final t = s.theme?.split(' > ').first ?? '';
      if (t.isNotEmpty) count[t] = (count[t] ?? 0) + 1;
    }
    return count;
  }

  String get _makeup {
    final sealed = sets.where((s) => s.status == 'sealed').length;
    final n = '${fmtCount(sets.length)} ${sets.length == 1 ? 'set' : 'sets'}';
    return sealed == sets.length ? '$n, all sealed'
        : sealed == 0 ? '$n, all opened' : '$n, $sealed sealed';
  }

  @override
  Widget build(BuildContext context) {
    final story = options.format == ShareFormat.story;
    final roi = _roi;
    final top = (sets.where((s) => s.roi != null).toList()
        ..sort((a, b) => b.roi!.compareTo(a.roi!)))
        // Story has room for more when there is no theme bar.
        .take(story && _themeCount.length < 2 ? 4 : 3).toList();
    final subject = label ?? 'My collection';
    final gain = roi == null ? null
        : '${roi >= 0 ? '+' : ''}${roi.round()}%';
    final color = _c.delta(roi ?? 0);

    return Stack(fit: StackFit.expand, children: [
      if (options.photo != null) ...[
        SharePhoto(options.photo!),
        DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [_c.surface.withValues(alpha: .72),
              _c.surface.withValues(alpha: .9)],
        ))),
      ] else
        DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          stops: const [.4, 1],
          colors: [_c.surface, Color.lerp(_c.surface, color, .1)!],
        ))),
      Padding(
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const ShareBrand(),
          SizedBox(height: story ? 34 : 14),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(roi == null ? subject
                      : '$subject is ${roi >= 0 ? 'up' : 'down'}',
                  maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: BrikType.ui(size: 16, color: _c.tx2)),
              FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
                child: Text(gain ?? fmtCount(sets.length), maxLines: 1,
                    style: BrikType.num(size: story ? 84 : 62,
                        color: gain == null ? _c.tx : color,
                        weight: FontWeight.w800)
                        .copyWith(height: 1.12, letterSpacing: -4))),
              Text(_makeup, style: BrikType.num(size: 16, color: _c.tx,
                  weight: FontWeight.w500)),
              if (options.dollars && _market > 0) ...[
                const SizedBox(height: 2),
                Text('Worth ${fmtMoney(_market)}', style: BrikType.num(
                    size: 16, color: _c.tx)),
              ],
            ])),
            if (options.photo == null)
              _avatar(story ? 172 : 124),
          ]),
          SizedBox(height: story ? 24 : 12),
          if (top.isNotEmpty) Container(
            padding: EdgeInsets.fromLTRB(16, story ? 14 : 10, 16,
                story ? 6 : 2),
            decoration: _c.card(color: _c.cardBg.withValues(alpha: .92)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              Text('Top gainers', style: BrikType.ui(size: 15, color: _c.tx,
                  weight: FontWeight.w700)),
              for (final (i, s) in top.indexed)
                Container(
                  padding: EdgeInsets.symmetric(vertical: story ? 11 : 6),
                  decoration: i == 0 ? null : BoxDecoration(border: Border(
                      top: BorderSide(color: _c.hairline))),
                  child: Row(children: [
                    Expanded(child: Text(s.name.isEmpty ? s.num : s.name,
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: BrikType.ui(size: 15, color: _c.tx))),
                    const SizedBox(width: 10),
                    Text('${s.roi! >= 0 ? '+' : ''}${s.roi!.round()}%',
                        style: BrikType.num(size: 15, color: _c.delta(s.roi!),
                            weight: FontWeight.w700)),
                  ]),
                ),
            ]),
          ),
          if (story) ...[const SizedBox(height: 24), _themes()],
          const Spacer(),
          Text('Made with BrikStax',
              style: BrikType.ui(size: 13, color: _c.tx2)),
        ]),
      ),
    ]);
  }

  Widget _avatar(double height) {
    final s = AchievementService.instance.state;
    return SizedBox(width: height * .56, height: height, child: OverflowBox(
      maxWidth: height, alignment: Alignment.bottomCenter,
      child: PixelAvatarWidget(size: height * .86, animated: false,
          state: PixelAvatarState(headId: s.headId, hatId: s.hatId,
              torsoId: s.torsoId, legsId: s.legsId)),
    ));
  }

  /// The three biggest LEGO themes, plus everything else, as one bar.
  Widget _themes() {
    final list = _themeCount.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    if (list.length < 2) return const SizedBox.shrink();
    final rest = list.skip(3).fold(0, (a, e) => a + e.value);
    final shown = [
      for (final e in list.take(3)) (e.key, e.value),
      if (rest > 0) ('Other', rest),
    ];
    final colors = [_c.primary, _c.opened, _c.positive, _c.tx2];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ClipRRect(borderRadius: BorderRadius.circular(5), child: Row(children: [
        for (final (i, e) in shown.indexed) ...[
          if (i > 0) const SizedBox(width: 3),
          Expanded(flex: math.max(e.$2, 1),
              child: Container(height: 10, color: colors[i])),
        ],
      ])),
      const SizedBox(height: 10),
      Wrap(spacing: 14, runSpacing: 5, children: [
        for (final (i, e) in shown.indexed)
          Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 8, height: 8, decoration: BoxDecoration(
                color: colors[i], shape: BoxShape.circle)),
            const SizedBox(width: 6),
            Text('${e.$1} ${e.$2}', style: BrikType.num(size: 13,
                color: _c.tx2, weight: FontWeight.w500)),
          ]),
      ]),
    ]);
  }
}

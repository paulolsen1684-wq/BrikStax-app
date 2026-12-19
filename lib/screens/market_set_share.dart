// lib/screens/market_set_share.dart — Concept 2 "Share set" (2026-12-19).
//
// Shown instead of the classic SetShareScreen whenever the active theme is
// `flat` -- see the early return there. Mockup: docs/redesign/
// share_mockup_collection_den_screen.png (F). Cards: widgets/share/set_cards.dart.
//
// Dollar amounts stay off until turned on, like every share screen. Nothing
// is posted from here: Share opens the system share sheet.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/lego_set.dart';
import '../providers/collection.dart';
import '../services/api.dart';
import '../services/whats_new_service.dart';
import '../theme/app_themes.dart';
import '../theme/tokens.dart';
import '../widgets/market.dart';
import '../widgets/set_image.dart';
import '../widgets/share/photo_backdrop.dart';
import '../widgets/share/set_cards.dart';
import '../widgets/whats_new_banner.dart';

class MarketSetShare extends StatefulWidget {
  final LegoSet set;
  const MarketSetShare({super.key, required this.set});
  @override State<MarketSetShare> createState() => _MarketSetShareState();
}

class _MarketSetShareState extends State<MarketSetShare> {
  final _pages = PageController();
  final _keys = [for (final _ in SetCardStyle.values) GlobalKey()];
  SetCardStyle _style = SetCardStyle.ticker;
  ShareFormat _format = ShareFormat.story;
  bool _dollars = false;
  bool _sharing = false;
  bool _artLoading = true; // sharing waits, so no card goes out half drawn
  SetArt? _art;
  File? _photo;
  late LegoSet _set = widget.set;

  @override
  void initState() {
    super.initState();
    _loadArt();
    _loadRetirement();
    _quest('open_share_card');
  }

  @override
  void dispose() {
    _pages.dispose();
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

  void _quest(String task) =>
      WhatsNewService.instance.completeTask(task).then((r) {
        if (mounted) showWhatsNewFeedback(context, r);
      });

  Future<void> _pickPhoto() async {
    final photo = await pickBackdropPhoto(context);
    if (photo == null || !mounted) return;
    // Decode first, so a quick Share can't capture an empty frame.
    await precacheImage(FileImage(photo), context);
    if (mounted) setState(() => _photo = photo);
  }

  Future<void> _share(BuildContext button) async {
    final box = button.findRenderObject() as RenderBox?;
    final origin = box == null
        ? null : box.localToGlobal(Offset.zero) & box.size; // iPad needs it
    setState(() => _sharing = true);
    var ok = false;
    try {
      final card = _keys[_style.index].currentContext?.findRenderObject();
      if (card is RenderRepaintBoundary) {
        final image = await card.toImage(pixelRatio: 3);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        if (data != null) {
          await SharePlus.instance.share(ShareParams(
            files: [XFile.fromData(data.buffer.asUint8List(),
                mimeType: 'image/png', name: 'brikstax_set.png')],
            text: 'My ${_set.name}, tracked with BrikStax 🧱',
            sharePositionOrigin: origin,
          ));
          ok = true;
        }
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() => _sharing = false);
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Couldn\'t create the image. Try again.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    return Scaffold(
      backgroundColor: bt.surface,
      body: SafeArea(child: LayoutBuilder(builder: (context, box) {
        // Landscape and the inner screen of a foldable: side by side.
        final wide = box.maxWidth >= 600;
        return Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(BrikSpace.lg, 4, 4, 4),
            child: Row(children: [
              Expanded(child: Text('Share set', style: BrikType.ui(
                  size: 20, color: bt.tx, weight: FontWeight.w700))),
              IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.maybePop(context),
                icon: Icon(Icons.close, color: bt.tx2),
              ),
            ]),
          ),
          Expanded(child: wide
              ? Row(children: [
                  Expanded(child: _preview()),
                  SizedBox(width: 340, child: Center(
                      child: SingleChildScrollView(child: _controls(bt)))),
                ])
              : Column(children: [
                  Expanded(child: _preview()),
                  _controls(bt),
                ])),
        ]);
      })),
    );
  }

  Widget _preview() => PageView(
        controller: _pages,
        onPageChanged: (i) => setState(() => _style = SetCardStyle.values[i]),
        children: [
          for (final s in SetCardStyle.values)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: BrikSpace.lg,
                  vertical: BrikSpace.sm),
              // The frame is outside the boundary, so it isn't exported.
              child: FittedBox(child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14)),
                foregroundDecoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: context.bt.hairline)),
                child: RepaintBoundary(
                  key: _keys[s.index],
                  child: SetShareCard(style: s, format: _format,
                      set: _set, showDollars: _dollars,
                      art: _art, photo: _photo),
                ),
              )),
            ),
        ],
      );

  Widget _controls(BrikStaxColors bt) {
    final s = _set;
    final hasDollars = s.effectivePaid != null || s.ebayAvg != null;
    final label = BrikType.ui(size: 15, color: bt.tx);
    Widget link(String text, VoidCallback onTap) => TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(foregroundColor: bt.primary,
              minimumSize: const Size(48, 44)),
          child: Text(text, style: BrikType.ui(size: 15, color: bt.primary,
              weight: FontWeight.w600)),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(BrikSpace.lg, BrikSpace.sm,
          BrikSpace.lg, BrikSpace.lg),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        SegmentedPills<SetCardStyle>(
          values: SetCardStyle.values,
          selected: _style,
          label: (v) => v.label,
          onChanged: (v) => _pages.animateToPage(v.index,
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOut),
        ),
        const SizedBox(height: BrikSpace.sm),
        SegmentedPills<ShareFormat>(
          values: ShareFormat.values,
          selected: _format,
          label: (v) => v == ShareFormat.story ? 'Story' : 'Post',
          onChanged: (v) {
            setState(() => _format = v);
            if (v == ShareFormat.post) _quest('try_post_format');
          },
        ),
        const SizedBox(height: BrikSpace.xs),
        if (hasDollars)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text('Show dollar amounts', style: label),
            value: _dollars,
            activeTrackColor: bt.primary,
            inactiveThumbColor: bt.tx2,
            inactiveTrackColor: bt.surfaceElevated,
            trackOutlineColor: WidgetStatePropertyAll(bt.hairline),
            onChanged: (v) => setState(() => _dollars = v),
          ),
        Row(children: [
          Expanded(child: Text('Use my own photo', style: label)),
          if (_photo != null)
            link('Remove', () => setState(() => _photo = null)),
          link(_photo == null ? 'Add' : 'Change', _pickPhoto),
        ]),
        if (s.roi != null && s.ebayAvgIsFallback)
          Padding(
            padding: const EdgeInsets.only(bottom: BrikSpace.sm),
            child: WarningChip(s.status == 'sealed'
                ? 'Gain uses the Opened price'
                : 'Gain uses the Sealed price'),
          ),
        const SizedBox(height: BrikSpace.xs),
        Builder(builder: (button) => FilledButton(
          onPressed: _sharing || _artLoading ? null : () => _share(button),
          style: FilledButton.styleFrom(
            backgroundColor: bt.primary,
            foregroundColor: const Color(0xFF17120A),
            disabledBackgroundColor: bt.primary.withValues(alpha: .4),
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(BrikRadius.control)),
          ),
          child: Text(_sharing ? 'Preparing…' : 'Share',
              style: BrikType.ui(size: 17, color: const Color(0xFF17120A),
                  weight: FontWeight.w700)),
        )),
      ]),
    );
  }
}

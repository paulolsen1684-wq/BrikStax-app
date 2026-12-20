// lib/widgets/share/share_studio.dart — the one share screen behind sets, the
// collection and the Den: pick a style, see it live, share it. Mockup:
// docs/redesign/share_mockup_collection_den_screen.png (F).
//
// Dollar amounts stay off until turned on. Nothing is posted from here: Share
// opens the system share sheet. Cards are laid out 360 wide and captured at
// 3x, which gives exactly 1080x1920 (Story) or 1080x1350 (Post).
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';
import '../../services/whats_new_service.dart';
import '../../theme/app_themes.dart';
import '../../theme/tokens.dart';
import '../market.dart';
import '../whats_new_banner.dart';
import 'photo_backdrop.dart';

class ShareOptions {
  final ShareFormat format;
  final bool dollars;
  final File? photo;
  const ShareOptions(this.format, this.dollars, this.photo);
}

class ShareStudio extends StatefulWidget {
  final String title, text, fileName;
  final List<String> styles;
  final Widget Function(int style, ShareOptions options) card;
  final bool Function(int style)? hasDollars; // null = every style
  final bool allowPhoto;
  final bool ready;      // false while a picture is still loading
  final String? warning; // shown above the button
  const ShareStudio({super.key, required this.title, required this.text,
      required this.fileName, required this.styles, required this.card,
      this.hasDollars, this.allowPhoto = true, this.ready = true,
      this.warning});

  @override State<ShareStudio> createState() => _ShareStudioState();
}

class _ShareStudioState extends State<ShareStudio> {
  final _pages = PageController();
  late final _keys = [for (final _ in widget.styles) GlobalKey()];
  int _style = 0;
  ShareFormat _format = ShareFormat.story;
  bool _dollars = false;
  bool _sharing = false;
  File? _photo;

  @override
  void initState() {
    super.initState();
    _quest('open_share_card');
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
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
      final card = _keys[_style].currentContext?.findRenderObject();
      if (card is RenderRepaintBoundary) {
        final image = await card.toImage(pixelRatio: 3);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        if (data != null) {
          await SharePlus.instance.share(ShareParams(
            files: [XFile.fromData(data.buffer.asUint8List(),
                mimeType: 'image/png', name: widget.fileName)],
            text: widget.text,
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
      body: SafeArea(child: Column(children: [
        MarketTopBar(widget.title),
        Expanded(child: LayoutBuilder(builder: (context, box) =>
            // Landscape and the inner screen of a foldable: side by side.
            box.maxWidth >= 600
                ? Row(children: [
                    Expanded(child: _preview()),
                    SizedBox(width: 340, child: Center(
                        child: SingleChildScrollView(child: _controls(bt)))),
                  ])
                : Column(children: [
                    Expanded(child: _preview()),
                    _controls(bt),
                  ]))),
      ])),
    );
  }

  Widget _preview() => PageView(
        controller: _pages,
        onPageChanged: (i) => setState(() => _style = i),
        children: [
          for (var i = 0; i < widget.styles.length; i++)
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
                  key: _keys[i],
                  child: MediaQuery.withNoTextScaling(child: SizedBox(
                    width: 360, height: _format.height,
                    child: ClipRect(child: widget.card(i,
                        ShareOptions(_format, _dollars, _photo))),
                  )),
                ),
              )),
            ),
        ],
      );

  Widget _controls(BrikStaxColors bt) {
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
        if (widget.styles.length > 1) ...[
          SegmentedPills<int>(
            values: [for (var i = 0; i < widget.styles.length; i++) i],
            selected: _style,
            label: (i) => widget.styles[i],
            onChanged: (i) => _pages.animateToPage(i,
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOut),
          ),
          const SizedBox(height: BrikSpace.sm),
        ],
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
        if (widget.hasDollars?.call(_style) ?? true)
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
        if (widget.allowPhoto)
          Row(children: [
            Expanded(child: Text('Use my own photo', style: label)),
            if (_photo != null)
              link('Remove', () => setState(() => _photo = null)),
            link(_photo == null ? 'Add' : 'Change', _pickPhoto),
          ]),
        if (widget.warning != null)
          Padding(padding: const EdgeInsets.only(bottom: BrikSpace.sm),
              child: WarningChip(widget.warning!)),
        const SizedBox(height: BrikSpace.xs),
        Builder(builder: (button) => FilledButton(
          onPressed: _sharing || !widget.ready ? null : () => _share(button),
          style: FilledButton.styleFrom(
            backgroundColor: bt.primary,
            foregroundColor: bt.onPrimary,
            disabledBackgroundColor: bt.primary.withValues(alpha: .4),
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(BrikRadius.control)),
          ),
          child: Text(_sharing ? 'Preparing…' : 'Share',
              style: BrikType.ui(size: 17, color: bt.onPrimary,
                  weight: FontWeight.w700)),
        )),
      ]),
    );
  }
}

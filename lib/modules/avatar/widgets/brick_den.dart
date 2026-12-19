// lib/modules/avatar/widgets/brick_den.dart
//
// Screen chrome only (header, back/share buttons) -- the actual scene,
// showcase, and trophy content lives in den_scene.dart's DenSceneContent,
// which this screen just embeds. That split exists so the Avatar Editor's
// Den tab can embed the exact same scene without a second full-Scaffold
// screen nested inside a TabBarView.
//
// Home-widget screenshot capture used to be wired up here (RepaintBoundary
// + DenScreenshotService), but that meant only THIS screen ever captured
// one -- avatar_editor.dart's Den tab embeds the exact same DenSceneContent
// without going through here, so the widget stayed on its generic fallback
// for anyone who viewed their Den that way instead. Moved into
// DenSceneContent itself so both embeddings trigger it.
import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';
import '../../../theme/app_themes.dart';
import '../../../theme/tokens.dart';
import 'avatar_editor.dart';
import 'den_scene.dart';
import 'den_share_screen.dart';

class BrickDenScreen extends StatefulWidget {
  const BrickDenScreen({super.key});

  @override
  State<BrickDenScreen> createState() => _BrickDenScreenState();
}

class _BrickDenScreenState extends State<BrickDenScreen> {
  /// Flat themes: The Den is a bottom tab (no back arrow at the root), and
  /// the only way to the avatar editor.
  Widget _marketHeader(BrikStaxColors bt) {
    void push(Widget s) => Navigator.push(context,
        MaterialPageRoute(builder: (_) => s));
    return Row(children: [
      if (ModalRoute.of(context)?.canPop ?? false)
        IconButton(tooltip: 'Back',
            icon: Icon(Icons.arrow_back_rounded, color: bt.tx),
            onPressed: () => Navigator.pop(context)),
      Expanded(child: Text('The Den', style: BrikType.ui(size: 22,
          color: bt.tx, weight: FontWeight.w800))),
      TextButton.icon(
        onPressed: () => push(const AvatarEditorScreen()),
        icon: Icon(Icons.checkroom_rounded, color: bt.primary, size: 20),
        label: Text('Edit Avatar', style: BrikType.ui(size: 14,
            color: bt.primary, weight: FontWeight.w600)),
      ),
      IconButton(tooltip: 'Share your Den',
          icon: Icon(Icons.ios_share_rounded, color: bt.tx2, size: 22),
          onPressed: () => push(const DenShareScreen())),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;

    return Scaffold(
      backgroundColor: bt.surface,
      body: Column(children: [
        // Header
        Container(
          decoration: BoxDecoration(
            color: bt.surface,
            border: Border(
                bottom: BorderSide(
                    color: bt.hairline, width: bt.flat ? 1 : BT.bw)),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: bt.flat ? _marketHeader(bt) : Row(children: [
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(
                      color: bt.cardBg,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                          color: bt.cardBorder, width: BT.bw),
                      boxShadow: [BoxShadow(
                          color: bt.shadowColor,
                          offset: const Offset(2, 2))],
                    ),
                    child: Icon(Icons.arrow_back_ios_new,
                        color: bt.tx, size: 16),
                  ),
                ),
                const SizedBox(width: 12),
                Text('The Brick Den',
                    style: BT.display(size: 26, color: bt.tx)),
                const Spacer(),
                GestureDetector(
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(
                          builder: (_) =>
                               DenShareScreen())),
                  child: Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(
                      color: BT.yellow,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                          color: BT.ink, width: BT.bw),
                      boxShadow: BT.shadowSm,
                    ),
                    child: const Icon(Icons.ios_share,
                        color: BT.ink, size: 18),
                  ),
                ),
              ]),
            ),
          ),
        ),

        Expanded(
          child: const DenSceneContent(),
        ),
      ]),
    );
  }
}

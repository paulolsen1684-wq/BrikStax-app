// lib/widgets/sheets.dart — bottom sheets for what came with an open set and
// where a set was bought.
import 'package:flutter/material.dart';
import '../models/lego_set.dart';
import '../theme/app_themes.dart';
import '../theme/tokens.dart';
import 'atoms.dart';

// ── Open set extras ───────────────────────────────────────────────────────────
class OpenExtrasSheet extends StatefulWidget {
  final OpenExtras initial;
  const OpenExtrasSheet({super.key, required this.initial});

  static Future<OpenExtras?> show(BuildContext context, OpenExtras current) =>
      showModalBottomSheet<OpenExtras>(
        context: context, isScrollControlled: true,
        builder: (_) => OpenExtrasSheet(initial: current),
      );

  @override State<OpenExtrasSheet> createState() => _OpenExtrasSheetState();
}

class _OpenExtrasSheetState extends State<OpenExtrasSheet> {
  late bool _box = widget.initial.hasBox;
  late bool _manual = widget.initial.hasManual;

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    return _SheetBody(
      title: 'What came with it?',
      sub: 'Boxes and manuals affect what an opened set is worth.',
      children: [
        _OptionRow(
          leading: Icon(Icons.inventory_2_outlined, size: 22,
              color: _box ? bt.primary : bt.tx2),
          label: 'Original box', selected: _box,
          onTap: () => setState(() => _box = !_box),
        ),
        _OptionRow(
          leading: Icon(Icons.menu_book_outlined, size: 22,
              color: _manual ? bt.primary : bt.tx2),
          label: 'Instruction manual', selected: _manual,
          onTap: () => setState(() => _manual = !_manual),
        ),
        const SizedBox(height: BrikSpace.sm),
        FilledButton(
          onPressed: () => Navigator.pop(context,
              OpenExtras(hasBox: _box, hasManual: _manual)),
          style: FilledButton.styleFrom(
            backgroundColor: bt.primary, foregroundColor: bt.onPrimary,
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(BrikRadius.control)),
          ),
          child: Text('Save', style: BrikType.ui(size: 16,
              color: bt.onPrimary, weight: FontWeight.w700)),
        ),
      ],
    );
  }
}

// ── Purchase source ───────────────────────────────────────────────────────────
class PurchaseSourceSheet extends StatelessWidget {
  final PurchaseSource current;
  const PurchaseSourceSheet({super.key, required this.current});

  static Future<PurchaseSource?> show(
          BuildContext context, PurchaseSource current) =>
      showModalBottomSheet<PurchaseSource>(
        context: context, isScrollControlled: true,
        builder: (_) => PurchaseSourceSheet(current: current),
      );

  @override
  Widget build(BuildContext context) => _SheetBody(
        title: 'Where did you buy it?',
        sub: 'The LEGO Store and LEGO.com earn 5% back in Insider points.',
        children: [
          for (final s in PurchaseSource.values)
            _OptionRow(
              leading: Text(s.emoji, style: const TextStyle(fontSize: 20)),
              label: s.label,
              sub: s.earnsInsiderPoints ? 'Earns 5% Insider points' : null,
              selected: s == current,
              onTap: () => Navigator.pop(context, s),
            ),
        ],
      );
}

// ── Pieces ────────────────────────────────────────────────────────────────────
class _SheetBody extends StatelessWidget {
  final String title, sub;
  final List<Widget> children;
  const _SheetBody({required this.title, required this.sub,
      required this.children});

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    return SafeArea(child: ConstrainedBox(
      constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .85),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(BrikSpace.lg, BrikSpace.md,
            BrikSpace.lg, BrikSpace.lg),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SheetHandle(),
          const SizedBox(height: BrikSpace.sm),
          Text(title, style: BrikType.ui(size: 20, color: bt.tx,
              weight: FontWeight.w700)),
          const SizedBox(height: BrikSpace.xs),
          Text(sub, style: BrikType.ui(size: 14, color: bt.tx2)),
          const SizedBox(height: BrikSpace.lg),
          ...children,
        ]),
      ),
    ));
  }
}

class _OptionRow extends StatelessWidget {
  final Widget leading;
  final String label;
  final String? sub;
  final bool selected;
  final VoidCallback onTap;
  const _OptionRow({required this.leading, required this.label, this.sub,
      required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    return Padding(
      padding: const EdgeInsets.only(bottom: BrikSpace.sm),
      child: Semantics(button: true, selected: selected, child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(BrikRadius.control),
        child: Ink(
          padding: const EdgeInsets.symmetric(
              horizontal: BrikSpace.md, vertical: BrikSpace.md),
          decoration: BoxDecoration(
            color: selected ? bt.tint(bt.primary) : bt.cardBg,
            borderRadius: BorderRadius.circular(BrikRadius.control),
            border: Border.all(color: selected ? bt.primary : bt.hairline),
          ),
          child: Row(children: [
            SizedBox(width: 28, child: Center(child: leading)),
            const SizedBox(width: BrikSpace.md),
            Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: BrikType.ui(size: 15, color: bt.tx,
                  weight: FontWeight.w600)),
              if (sub != null)
                Text(sub!, style: BrikType.ui(size: 13, color: bt.tx2)),
            ])),
            if (selected) Icon(Icons.check_rounded, size: 20, color: bt.primary),
          ]),
        ),
      )),
    );
  }
}

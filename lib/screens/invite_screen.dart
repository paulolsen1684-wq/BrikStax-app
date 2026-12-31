// lib/screens/invite_screen.dart
//
// Invite a friend: your code and what it earns, the sheet a friend enters a
// code in, and the reward screen. Mockup: docs/redesign/new_player/invite.png.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../modules/avatar/data/backgrounds_art.dart' show denImageAsset;
import '../modules/avatar/services/achievement_service.dart';
import '../modules/avatar/widgets/base_avatar_figure.dart';
import '../providers/collection.dart';
import '../services/invite_service.dart';
import '../theme/app_themes.dart';
import '../theme/tokens.dart';
import '../widgets/atoms.dart' show SheetHandle;
import '../widgets/market.dart';

ButtonStyle _main(BrikStaxColors bt) => FilledButton.styleFrom(
    backgroundColor: bt.primary, foregroundColor: bt.onPrimary,
    disabledBackgroundColor: bt.surface2, disabledForegroundColor: bt.tx2,
    minimumSize: const Size.fromHeight(52),
    textStyle: BrikType.ui(size: 16, weight: FontWeight.w700),
    shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BrikRadius.control)));

class InviteScreen extends StatefulWidget {
  const InviteScreen({super.key});
  @override State<InviteScreen> createState() => _InviteScreenState();
}

class _InviteScreenState extends State<InviteScreen> {
  final _svc = InviteService.instance;
  bool _loading = true, _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_failed) setState(() { _failed = false; _loading = true; });
    final ok = await _svc.refresh();
    if (mounted) setState(() { _loading = false; _failed = !ok; });
  }

  Future<void> _send(BuildContext button) async {
    final code = _svc.code;
    if (code == null) return;
    final box = button.findRenderObject() as RenderBox?;
    await SharePlus.instance.share(ShareParams(
      text: 'I track my LEGO sets and what they\'re worth with BrikStax. '
          'Try it, and enter my code $code:\n${InviteService.linkFor(code)}',
      sharePositionOrigin: box == null
          ? null : box.localToGlobal(Offset.zero) & box.size, // iPad needs it
    ));
  }

  Future<void> _copy(String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Code copied')));
  }

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    return Scaffold(
      backgroundColor: bt.surface,
      body: Column(children: [
        const MarketTopBar('Invite a friend'),
        Expanded(child: ListenableBuilder(listenable: _svc, builder: (_, __) =>
          SingleChildScrollView(
            padding: const EdgeInsets.all(BrikSpace.lg),
            child: Center(child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                Text('When a friend enters your code and adds '
                    '${InviteService.setsNeeded} sets, you get a reward.',
                    style: BrikType.ui(size: 16, color: bt.tx2, height: 1.45)),
                const SizedBox(height: BrikSpace.lg),
                _codeCard(bt),
                const SizedBox(height: BrikSpace.md),
                Builder(builder: (b) => FilledButton(style: _main(bt),
                    onPressed: _svc.code == null ? null : () => _send(b),
                    child: const Text('Send an invite'))),
                const SizedBox(height: BrikSpace.lg),
                _rewards(bt),
                const SizedBox(height: BrikSpace.md),
                Text(_status(), style: BrikType.ui(size: 14, color: bt.tx2,
                    height: 1.4)),
              ]),
            )),
          ))),
      ]),
    );
  }

  String _status() {
    final n = _svc.friends, w = _svc.waiting, next = _svc.next;
    return [
      if (n == 0) 'No friends have joined yet.'
      else '$n ${n == 1 ? 'friend has' : 'friends have'} joined.',
      if (w > 0) '$w more entered your code and '
          '${w == 1 ? 'is' : 'are'} still adding sets.',
      if (n > 0 && next != null) '${next.friends - n} more for the '
          '${next.name}.',
    ].join(' ');
  }

  Widget _codeCard(BrikStaxColors bt) {
    final code = _svc.code;
    return Container(
      constraints: const BoxConstraints(minHeight: 116),
      padding: const EdgeInsets.all(BrikSpace.lg),
      decoration: bt.card(),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        if (code != null) ...[
          Text('Your code', style: BrikType.ui(size: 14, color: bt.tx2)),
          const SizedBox(height: 4),
          FittedBox(fit: BoxFit.scaleDown, child: Text(code,
              semanticsLabel: code.split('').join(' '),
              style: BrikType.num(size: 36, color: bt.primary,
                  weight: FontWeight.w800).copyWith(letterSpacing: 5))),
          TextButton(onPressed: () => _copy(code),
              child: Text('Copy', style: BrikType.ui(size: 14,
                  color: bt.tx2, weight: FontWeight.w600))),
        ] else if (_loading)
          const Center(child: CircularProgressIndicator())
        else ...[
          Text('Couldn\'t get your code. Check your connection.',
              textAlign: TextAlign.center,
              style: BrikType.ui(size: 14, color: bt.tx2)),
          TextButton(onPressed: _load, child: Text('Try again',
              style: BrikType.ui(size: 14, color: bt.primary,
                  weight: FontWeight.w600))),
        ],
      ]),
    );
  }

  Widget _rewards(BrikStaxColors bt) => Container(
    padding: const EdgeInsets.symmetric(horizontal: BrikSpace.lg),
    decoration: bt.card(),
    child: Column(children: [
      for (final (i, r) in inviteRewards.indexed) ...[
        if (i > 0) Divider(height: 1, color: bt.cardBorder),
        MergeSemantics(child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(children: [
            Container(width: 36, height: 36, alignment: Alignment.center,
              decoration: BoxDecoration(shape: BoxShape.circle,
                  color: _svc.friends >= r.friends ? bt.primary : bt.cardBorder),
              child: _svc.friends >= r.friends
                  ? Icon(Icons.check_rounded, size: 20, color: bt.onPrimary,
                      semanticLabel: 'Earned')
                  : Text('${r.friends}', style: BrikType.num(size: 15,
                      color: bt.tx, weight: FontWeight.w700))),
            const SizedBox(width: BrikSpace.md),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              Text(r.friends == 1 ? '1 friend' : '${r.friends} friends',
                  style: BrikType.ui(size: 13, color: bt.tx2)),
              Text(r.name, style: BrikType.ui(size: 16, color: bt.tx,
                  weight: FontWeight.w600)),
            ])),
            if (r.items.isNotEmpty) InviteRewardArt(r, size: 60),
          ]),
        )),
      ],
    ]),
  );
}

/// The outfit on a figure, or the room.
class InviteRewardArt extends StatelessWidget {
  final InviteReward reward;
  final double size;
  const InviteRewardArt(this.reward, {super.key, required this.size});

  @override
  Widget build(BuildContext context) {
    if (reward.isRoom) {
      return ClipRRect(borderRadius: BorderRadius.circular(BrikRadius.badge),
          child: Image.asset(denImageAsset(reward.items.first)!,
              height: size, width: size * 1.35, fit: BoxFit.cover));
    }
    final [legs, torso, hat] = reward.items;
    return SizedBox(width: size, height: size, child: FittedBox(
        child: SizedBox(width: 96, height: 182, child: BaseAvatarFigure.of(
            headId: AchievementService.instance.state.headId ?? 'px_head_01',
            legsId: legs, torsoId: torso, hatId: hat))));
  }
}

// ── Entering a friend's code ──────────────────────────────────────────────────
class FriendCodeSheet extends StatefulWidget {
  final String initial;
  const FriendCodeSheet({super.key, this.initial = ''});

  static Future<void> show(BuildContext context, {String code = ''}) =>
      showModalBottomSheet<void>(
        context: context, isScrollControlled: true, useSafeArea: true,
        backgroundColor: context.bt.surface,
        builder: (_) => FriendCodeSheet(initial: code),
      );

  @override State<FriendCodeSheet> createState() => _FriendCodeSheetState();
}

class _FriendCodeSheetState extends State<FriendCodeSheet> {
  late final _text = TextEditingController(text: widget.initial);
  bool _busy = false, _done = InviteService.instance.usedCode != null;
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _use() async {
    if (_busy) return;
    setState(() { _busy = true; _error = null; });
    final error = await InviteService.instance.useCode(
        _text.text, context.read<CollectionProvider>().sets);
    if (mounted) setState(() { _busy = false; _error = error; _done = error == null; });
  }

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    final left = InviteService.setsNeeded -
        context.watch<CollectionProvider>().sets.length;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(BrikSpace.xl, BrikSpace.md, BrikSpace.xl,
          BrikSpace.xl + MediaQuery.viewInsetsOf(context).bottom
              + MediaQuery.paddingOf(context).bottom),
      child: Column(mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Center(child: SheetHandle()),
        const SizedBox(height: BrikSpace.lg),
        Text(_done ? 'Code added' : 'Enter a friend\'s code',
            style: BrikType.ui(size: 22, color: bt.tx, weight: FontWeight.w700)),
        const SizedBox(height: BrikSpace.sm),
        Text(!_done ? 'It\'s in the invite they sent you.'
            : left > 0 ? 'Add $left more ${left == 1 ? 'set' : 'sets'} and '
                'your friend gets a reward.'
            : 'Your friend gets their reward. Thanks for joining!',
            style: BrikType.ui(size: 15, color: bt.tx2, height: 1.4)),
        const SizedBox(height: BrikSpace.lg),
        if (!_done) ...[
          TextField(controller: _text, autofocus: widget.initial.isEmpty,
            textCapitalization: TextCapitalization.characters,
            autocorrect: false, enableSuggestions: false,
            textAlign: TextAlign.center, maxLength: 8,
            onSubmitted: (_) => _use(),
            style: BrikType.num(size: 26, color: bt.tx,
                weight: FontWeight.w700).copyWith(letterSpacing: 4),
            decoration: InputDecoration(counterText: '', hintText: 'ABC123',
                errorText: _error, errorMaxLines: 3,
                hintStyle: BrikType.num(size: 26, color: bt.txMuted)
                    .copyWith(letterSpacing: 4))),
          const SizedBox(height: BrikSpace.lg),
        ],
        FilledButton(style: _main(bt),
            onPressed: _busy ? null
                : _done ? () => Navigator.pop(context) : _use,
            child: Text(_busy ? 'Checking…' : _done ? 'Done' : 'Use this code')),
      ]),
    );
  }
}

// ── The reward ────────────────────────────────────────────────────────────────
class InviteRewardScreen extends StatelessWidget {
  final InviteReward reward;
  const InviteRewardScreen(this.reward, {super.key});

  static Future<void> show(BuildContext context, InviteReward r) =>
      Navigator.of(context, rootNavigator: true).push(PageRouteBuilder<void>(
        pageBuilder: (_, __, ___) => InviteRewardScreen(r),
        transitionsBuilder: (_, a, __, child) =>
            FadeTransition(opacity: a, child: child),
      ));

  Future<void> _use(BuildContext context) async {
    final svc = AchievementService.instance, s = svc.state;
    if (reward.isRoom) {
      await svc.updateState(s.copyWith(backgroundId: reward.items.first));
    } else if (reward.items.isNotEmpty) {
      final [legs, torso, hat] = reward.items;
      await svc.updateState(
          s.copyWith(legsId: legs, torsoId: torso, hatId: hat));
    }
    if (context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    final n = reward.friends, items = reward.items.isNotEmpty;
    return Scaffold(
      backgroundColor: bt.surface,
      body: SafeArea(child: LayoutBuilder(builder: (context, box) =>
        SingleChildScrollView(child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: Center(child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Padding(padding: const EdgeInsets.all(BrikSpace.xl),
              child: Column(mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(n == 1 ? 'A friend joined' : '$n friends joined',
                    textAlign: TextAlign.center,
                    style: BrikType.ui(size: 28, color: bt.tx,
                        weight: FontWeight.w800)),
                const SizedBox(height: BrikSpace.sm),
                Text(items ? 'You unlocked the ${reward.name}.'
                    : 'You got ${reward.name}.', textAlign: TextAlign.center,
                    style: BrikType.ui(size: 16, color: bt.tx2)),
                const SizedBox(height: BrikSpace.xl),
                SizedBox(height: 280, child: Center(child: items
                    ? InviteRewardArt(reward, size: reward.isRoom ? 210 : 280)
                    : Text('+${reward.briks}', style: BrikType.num(size: 88,
                        color: bt.primary, weight: FontWeight.w800)))),
                const SizedBox(height: BrikSpace.xl),
                FilledButton(style: _main(bt), onPressed: () => _use(context),
                    child: Text(!items ? 'Nice' : reward.isRoom
                        ? 'Use this room' : 'Wear it')),
                if (items) TextButton(onPressed: () => Navigator.pop(context),
                    child: Text('Later', style: BrikType.ui(size: 15,
                        color: bt.tx2, weight: FontWeight.w600))),
              ])),
          )),
        )),
      )),
    );
  }
}

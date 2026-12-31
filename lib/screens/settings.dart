// lib/screens/settings.dart — BrikStax Brick UI
import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../providers/collection.dart';
import '../theme/app_theme.dart';
import '../theme/app_themes.dart';
import '../theme/tokens.dart';
import '../utils/share_file.dart';
import '../widgets/market.dart';
import '../widgets/atoms.dart';
import '../screens/theme_picker_screen.dart';
import '../modules/avatar/services/dev_mode.dart';
import '../modules/avatar/widgets/pixel_avatar_preview_screen.dart';
import '../modules/avatar/widgets/pixel_item_tuner_screen.dart';
import '../modules/avatar/widgets/den_layout_tuner_screen.dart';
import 'push_test_screen.dart';
import 'deal_history_screen.dart';
import 'parts_merger_screen.dart';
import 'collection_share_screen.dart';
import 'invite_screen.dart';
import '../services/constants.dart' show kSiteUrl;
import '../services/backup_service.dart';
import '../services/invite_service.dart';
import '../services/local_notification_service.dart';
import 'package:http/http.dart' as http;
import '../utils/money.dart';
import '../services/currency_service.dart';
import 'currency_sheet.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override State<SettingsScreen> createState() => _State();
}

class _State extends State<SettingsScreen> {
  bool _fillRetailBusy = false;
  bool _fillImagesBusy = false;
  bool _importRbBusy   = false;
  int  _progDone = 0, _progTotal = 0;
  final _rbCtrl = TextEditingController();

  static const String _kFeedbackForm  = 'https://docs.google.com/forms/d/e/1FAIpQLSes471gG7jptEtzWDtJ3zB5haOXwu4Td_loctCvAYz9sk5TYw/viewform';
  static const String _kPrivacyPolicy = '$kSiteUrl/privacy';
  static const String _kTermsOfService= '$kSiteUrl/terms';
  static const String _kAppStoreReview =
      'https://apps.apple.com/app/id6794055836?action=write-review';
  static const String _kPlayListing   =
      'https://play.google.com/store/apps/details?id=com.brixstax.android';

  @override
  void dispose() { _rbCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;

    return Consumer<CollectionProvider>(
      builder: (_, col, __) => CustomScrollView(
        slivers: [

          // ── Header ───────────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: MarketTopBar('Settings', actions: [
              Padding(padding: const EdgeInsets.only(right: 8),
                  child: FutureBuilder<PackageInfo>(
                    future: PackageInfo.fromPlatform(),
                    builder: (_, v) => Text(
                        v.hasData ? 'v${v.data!.version}' : '',
                        style: BT.mono(size: 10)),
                  )),
            ]),
          ),

          // ── Appearance ───────────────────────────────────────────────────
          _header(bt, 'Appearance'),
          _tile(bt,
            icon: Icons.palette_outlined, bg: BT.c.tint(BT.c.primary),
            iconColor: BT.c.primary,
            title: 'Themes',
            sub: 'Change the colors, and unlock more',
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const ThemePickerScreen())),
          ),
          _tile(bt,
            icon: Icons.currency_exchange, bg: BT.c.tint(BT.c.primary),
            iconColor: BT.c.primary,
            title: 'Currency',
            sub: 'How prices are shown',
            value: '${CurrencyService.instance.current.symbol} '
                '${CurrencyService.instance.current.name.toUpperCase()}',
            onTap: () => CurrencySheet.show(context),
          ),

          // ── Friends ──────────────────────────────────────────────────────
          if (InviteService.instance.enabled) ...[
            _header(bt, 'Friends'),
            _tile(bt,
              icon: Icons.group_add_outlined, bg: BT.c.tint(BT.c.primary),
              iconColor: BT.c.primary,
              title: 'Invite a friend',
              sub: 'Share your code and earn an outfit and a new room',
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const InviteScreen())),
            ),
            if (InviteService.instance.usedCode == null &&
                InviteService.canUseCode(
                    context.watch<CollectionProvider>().sets, DateTime.now()))
              _tile(bt,
                icon: Icons.redeem_outlined, bg: BT.c.tint(BT.c.positive),
                iconColor: BT.c.positive,
                title: 'I have a friend\'s code',
                sub: 'Enter it so they get their reward',
                onTap: () async {
                  await FriendCodeSheet.show(context);
                  if (mounted) setState(() {});
                },
              ),
          ],

          // ── Tools ────────────────────────────────────────────────────────
          _header(bt, 'Tools'),
          _tile(bt,
            icon: Icons.merge_type, bg: BT.c.tint(BT.c.opened),
            iconColor: BT.c.opened,
            title: 'Parts Merger',
            sub: 'Combine piece lists from up to 20 sets into one BrickLink export',
            onTap: () => Navigator.push(context, MaterialPageRoute(
                builder: (_) => const PartsMergerScreen())),
          ),
          _tile(bt,
            icon: Icons.ios_share, bg: BT.c.tint(BT.c.primary),
            iconColor: BT.c.primary,
            title: 'Share Your Collection',
            sub: 'A stat card for Instagram & co. Prices are hidden by default',
            onTap: () => Navigator.push(context, MaterialPageRoute(
                builder: (_) => const CollectionShareScreen())),
          ),

          // ── Deals ────────────────────────────────────────────────────────
          // Every deal posted via Discord's /deal etc. lives on the server,
          // but DealOfDayCard only ever surfaces the single most recent one
          // -- this is the only place the rest are actually visible.
          _header(bt, 'Deals'),
          _tile(bt,
            icon: Icons.local_offer_outlined, bg: BT.c.tint(BT.c.positive),
            iconColor: BT.c.positive,
            title: 'Deal History',
            sub: 'Every live deal, not just today\'s featured one',
            onTap: () => Navigator.push(context, MaterialPageRoute(
                builder: (_) => const DealHistoryScreen())),
          ),

          // ── Daily Reminder ───────────────────────────────────────────────
          // Real, always-visible feature (unlike the FCM push stack below,
          // which stays dev-gated) -- entirely on-device local
          // notifications, no server involvement, so there's no rollout
          // risk in shipping it to everyone from the start.
          _header(bt, 'Daily Reminder'),
          const SliverToBoxAdapter(child: _DailyReminderOptIn()),

          // Push (FCM) notifications have no Settings UI at all as of
          // 2026-08-26 -- see push_service.dart's header comment. It's a
          // silent, automatic activation (DevMode or a server-controlled
          // feature flag gate it), matching how camera permission works
          // elsewhere in this app: one OS system prompt, no separate
          // in-app "enable notifications" toggle to find.

          // ── eBay ─────────────────────────────────────────────────────────
          _header(bt, 'eBay Prices'),
          _tile(bt,
            icon: Icons.refresh, bg: BT.c.tint(BT.c.warning),
            iconColor: BT.c.warning,
            title: 'Refresh eBay prices',
            sub: '${col.quotaLeft}/3 calls remaining · only fetches stale sets',
            busy: col.ebayState == RefreshState.running,
            onTap: col.ebayState == RefreshState.running || col.quotaLeft <= 0
                ? null
                : () => col.refreshEbay(onError: (e) => _snack(e)),
          ),
          _tile(bt,
            icon: Icons.refresh_outlined, bg: bt.surface2,
            iconColor: bt.tx2,
            title: 'Force refresh all',
            sub: 'Ignores staleness — re-fetches all sets',
            onTap: col.ebayState == RefreshState.running || col.quotaLeft <= 0
                ? null
                : () => col.refreshEbay(forceAll: true, onError: (e) => _snack(e)),
          ),
          if (DevMode.instance.isOn)
            const SliverToBoxAdapter(child: _EbayUsageTile()),

          if (DevMode.instance.isOn) ...[
            _header(bt, 'Developer'),
            _tile(bt,
              icon: Icons.face_retouching_natural, bg: bt.surface2,
              iconColor: bt.tx2,
              title: 'Pixel Avatar Preview',
              sub: 'New ground-up art system — not live yet',
              onTap: () => Navigator.push(context, MaterialPageRoute(
                  builder: (_) => const PixelAvatarPreviewScreen())),
            ),
            _tile(bt,
              icon: Icons.open_with, bg: bt.surface2,
              iconColor: bt.tx2,
              title: 'Item Position Tuner',
              sub: 'Drag/pinch to fix outlier items one at a time',
              onTap: () => Navigator.push(context, MaterialPageRoute(
                  builder: (_) => const PixelItemTunerScreen())),
            ),
            _tile(bt,
              icon: Icons.chair_alt, bg: bt.surface2,
              iconColor: bt.tx2,
              title: 'Den Layout Tuner',
              sub: 'Avatar and item placement in the home-screen widget',
              onTap: () => Navigator.push(context, MaterialPageRoute(
                  builder: (_) => const DenLayoutTunerScreen())),
            ),
            _tile(bt,
              icon: Icons.notifications_active_outlined, bg: bt.surface2,
              iconColor: bt.tx2,
              title: 'Push Notifications (Dev)',
              sub: 'FCM token + registration test — Android only, not sending yet',
              onTap: () => Navigator.push(context, MaterialPageRoute(
                  builder: (_) => const PushTestScreen())),
            ),
          ],

          // ── Fill missing ─────────────────────────────────────────────────
          _header(bt, 'Fill missing data'),
          _tile(bt,
            icon: Icons.sell_outlined, bg: BT.c.tint(BT.c.primary),
            iconColor: BT.c.primary,
            title: 'Fill retail prices',
            sub: _fillRetailBusy
                ? 'Filling $_progDone / $_progTotal…'
                : 'Auto-fill MSRP from BrickSet',
            busy: _fillRetailBusy,
            progress: _progTotal > 0 ? _progDone / _progTotal : null,
            onTap: _fillRetailBusy ? null : () => _fillRetail(col),
          ),
          _tile(bt,
            icon: Icons.image_outlined, bg: BT.c.tint(BT.c.primary),
            iconColor: BT.c.primary,
            title: 'Fill images',
            sub: _fillImagesBusy
                ? 'Fetching $_progDone / $_progTotal…'
                : 'Pull set images from Rebrickable',
            busy: _fillImagesBusy,
            progress: _progTotal > 0 ? _progDone / _progTotal : null,
            onTap: _fillImagesBusy ? null : () => _fillImages(col),
          ),

          // ── Import ───────────────────────────────────────────────────────
          _header(bt, 'Import'),
          _tile(bt,
            icon: Icons.cloud_download_outlined, bg: BT.c.tint(BT.c.positive),
            iconColor: BT.c.positive,
            title: 'Import from Rebrickable',
            sub: 'Sync your full Rebrickable collection',
            busy: _importRbBusy,
            onTap: () => _showRbImport(col),
          ),

          // ── Export ───────────────────────────────────────────────────────
          _header(bt, 'Export'),
          _tile(bt,
            icon: Icons.ios_share_outlined, bg: bt.surface2,
            iconColor: bt.tx2,
            title: 'Backup collection',
            sub: 'Share .json · store offline',
            onTap: () => _backupJson(col),
          ),
          _tile(bt,
            icon: Icons.table_chart_outlined, bg: bt.surface2,
            iconColor: bt.tx2,
            title: 'Export CSV',
            sub: 'Open in Excel · Sheets · Numbers',
            onTap: () => _exportCsv(col),
          ),

          // ── Feedback & support ───────────────────────────────────────────
          _header(bt, 'Feedback & support'),
          _tile(bt,
            icon: Icons.feedback_outlined, bg: BT.c.tint(BT.c.primary),
            iconColor: BT.c.primary,
            title: 'Send feedback',
            sub: 'Report a bug or share an idea',
            onTap: () => _openUrl(_kFeedbackForm, 'feedback form'),
          ),
          _tile(bt,
            icon: Icons.star_outline, bg: BT.c.tint(BT.c.primary),
            iconColor: BT.c.primary,
            title: 'Rate BrikStax',
            sub: Platform.isIOS ? 'Leave a review on the App Store'
                : 'Leave a review on Google Play',
            onTap: () => Platform.isIOS
                ? _openUrl(_kAppStoreReview, 'App Store')
                : _openUrl(_kPlayListing, 'Play Store'),
          ),

          // ── Restore ──────────────────────────────────────────────────────
          _header(bt, 'Restore'),
          _tile(bt,
            icon: Icons.settings_backup_restore, bg: BT.c.tint(BT.c.positive),
            iconColor: BT.c.positive,
            title: 'Restore from backup',
            sub: 'Paste a backup .json to bring everything back',
            onTap: () => _showRestore(col),
          ),

          // ── Legal & about ────────────────────────────────────────────────
          _header(bt, 'Legal & about'),
          _tile(bt,
            icon: Icons.privacy_tip_outlined, bg: bt.surface2,
            iconColor: bt.tx2,
            title: 'Privacy policy',
            sub: 'How your data is handled',
            onTap: () => _openUrl(_kPrivacyPolicy, 'privacy policy'),
          ),
          _tile(bt,
            icon: Icons.description_outlined, bg: bt.surface2,
            iconColor: bt.tx2,
            title: 'Terms of service',
            sub: 'The rules for using BrikStax',
            onTap: () => _openUrl(_kTermsOfService, 'terms'),
          ),
          _tile(bt,
            icon: Icons.info_outline, bg: bt.surface2,
            iconColor: bt.tx2,
            title: 'About BrikStax',
            sub: 'Version, credits & data sources',
            onTap: () => _showAbout(bt),
          ),

          // ── Danger ───────────────────────────────────────────────────────
          _header(bt, 'Danger zone'),
          _tile(bt,
            icon: Icons.delete_outline, bg: BT.c.tint(BT.c.negative),
            iconColor: BT.c.negative,
            title: 'Clear all data',
            sub: 'Remove all sets — cannot be undone. Backup first!',
            onTap: () => _clearAll(col, bt),
          ),

          const SliverPadding(padding: EdgeInsets.only(bottom: 80)),
        ],
      ),
    );
  }

  // ── Handlers ─────────────────────────────────────────────────────────────

  Future<void> _fillRetail(CollectionProvider col) async {
    setState(() { _fillRetailBusy = true; _progDone = 0; _progTotal = 0; });
    final ok = await col.fillRetail(
        onProgress: (d, t) => _update(() { _progDone=d; _progTotal=t; }));
    _update(() => _fillRetailBusy = false);
    _snack('Filled $ok retail price${ok!=1?"s":""}');
  }

  Future<void> _fillImages(CollectionProvider col) async {
    setState(() { _fillImagesBusy = true; _progDone = 0; _progTotal = 0; });
    final ok = await col.fillImages(
        onProgress: (d, t) => _update(() { _progDone=d; _progTotal=t; }));
    _update(() => _fillImagesBusy = false);
    _snack('Updated $ok image${ok!=1?"s":""}');
  }

  void _showRbImport(CollectionProvider col) {
    final bt = context.bt;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: bt.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: bt.cardBorder, width: BT.bw),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            left: 20, right: 20, top: 20,
          ),
          child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SheetHandle(),
            const SizedBox(height: 14),
            Text('Import from Rebrickable',
                style: BT.display(size: 24, color: bt.tx)),
            const SizedBox(height: 6),
            Text(
              'Enter your Rebrickable user token.\n'
              'Find it at rebrickable.com → Settings → API',
              style: BT.mono(size: 11, color: bt.tx2),
            ),
            const SizedBox(height: 14),
            Container(
              decoration: BoxDecoration(
                color: bt.cardBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: bt.cardBorder, width: BT.bw),
              ),
              child: TextField(
                controller: _rbCtrl,
                style: BT.mono(size: 14, color: bt.tx),
                decoration: InputDecoration(
                  hintText: 'e.g. abc123xyz',
                  hintStyle: BT.mono(size: 14, color: bt.txMuted),
                  border: kFieldBorder,
                  enabledBorder: kFieldBorder,
                  fillColor: bt.cardBg,
                  filled: true,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 12),
                ),
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: _importRbBusy ? null : () async {
                final token = _rbCtrl.text.trim();
                if (token.isEmpty) return;
                setState(() => _importRbBusy = true);
                Navigator.pop(ctx);
                try {
                  final count = await col.importFromRebrickable(token);
                  _snack('Imported $count set${count!=1?"s":""}');
                } catch (_) {
                  _snack('Couldn\'t read your Rebrickable sets. '
                      'Check the token and your connection.');
                } finally {
                  _update(() => _importRbBusy = false);
                }
              },
              child: _importRbBusy
                  ? CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation(BT.c.primary))
                  : const Text('Import collection'),
            ),
          ])),
        ),
      ),
    );
  }

  Future<void> _backupJson(CollectionProvider col) async {
    final String data;
    try {
      data = jsonEncode(await buildBackup(col));
    } catch (_) {
      _snack('Couldn\'t make the backup. Try again.');
      return;
    }
    final name = 'brikstax-${DateTime.now().toIso8601String().substring(0,10)}.json';
    if (!mounted) return;
    // Text is the easiest to paste back in Restore, but Android can't pass on
    // more than about 1 MB of it.
    if (data.length < 200000) {
      await shareOrExplain(context, ShareParams(text: data, subject: name,
          sharePositionOrigin: shareOrigin(context)));
    } else {
      await shareFile(context, utf8.encode(data),
          name: name, mimeType: 'application/json');
    }
  }

  Future<void> _exportCsv(CollectionProvider col) async {
    const hdr = 'Set #,Name,Condition,Qty,Pieces,Year,'
        'Retail,Paid,eBay Sealed,eBay Open,ROI %,Source,Notes,Retired,Currency';
    final cur = CurrencyService.instance.current.name.toUpperCase();
    final rows = col.sets.map((s) => [
      s.num, '"${s.name.replaceAll('"', '""')}"',
      s.status, s.qty, s.pieces ?? '', s.year ?? '',
      moneyInput(s.retail), moneyInput(s.paid),
      moneyInput(s.ebaySealed), moneyInput(s.ebayOpen),
      s.roi != null ? s.roi!.toStringAsFixed(2) : '',
      s.purchaseSource.label,
      '"${s.notes.replaceAll('"', '""')}"',
      s.retired ? 'yes' : 'no',
      cur,
    ].join(',')).join('\n');
    if (!mounted) return;
    await shareFile(context, utf8.encode('$hdr\n$rows'),
        name: 'brikstax-${DateTime.now().toIso8601String().substring(0,10)}.csv',
        mimeType: 'text/csv');
  }

  Future<void> _clearAll(CollectionProvider col, BrikStaxColors bt) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: bt.cardBg,
        title: Text('Clear all data?',
            style: BT.display(size: 22, color: bt.tx)),
        content: Text(
          'All ${col.count} sets will be permanently deleted.',
          style: BT.mono(size: 12, color: bt.tx2),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: BT.body(size: 14, color: bt.tx2)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: BT.c.negative, foregroundColor: Colors.white),
            child: const Text('Delete all'),
          ),
        ],
      ),
    );
    if (ok == true) {
      for (final s in col.sets.toList()) await col.remove(s.id);
    }
  }

  // These jobs carry on after you leave Settings.
  void _update(VoidCallback change) {
    if (mounted) setState(change);
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _openUrl(String url, String label) async {
    if (url.contains('YOUR_')) {
      _snack('$label link not set yet');
      return;
    }
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      _snack('Could not open the $label');
    }
  }

  void _showRestore(CollectionProvider col) {
    final bt = context.bt;
    final ctrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: bt.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: bt.cardBorder, width: BT.bw),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            left: 20, right: 20, top: 20,
          ),
          child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SheetHandle(),
            const SizedBox(height: 14),
            Text('Restore from backup',
                style: BT.display(size: 24, color: bt.tx)),
            const SizedBox(height: 6),
            Text(
              'Paste the contents of a BrikStax backup .json file below. '
              'What you have now is kept — the backup is merged in.',
              style: BT.mono(size: 11, color: bt.tx2),
            ),
            const SizedBox(height: 14),
            Container(
              decoration: BoxDecoration(
                color: bt.cardBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: bt.cardBorder, width: BT.bw),
              ),
              child: TextField(
                controller: ctrl,
                maxLines: 6,
                style: BT.mono(size: 12, color: bt.tx),
                decoration: InputDecoration(
                  hintText: '{"sets":[...],"v":"v2",...}',
                  hintStyle: BT.mono(size: 12, color: bt.txMuted),
                  border: kFieldBorder,
                  enabledBorder: kFieldBorder,
                  fillColor: bt.cardBg,
                  filled: true,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 12),
                ),
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: () async {
                final raw = ctrl.text.trim();
                if (raw.isEmpty) return;
                Navigator.pop(ctx);
                await _doRestore(col, raw);
              },
              child: const Text('Restore collection'),
            ),
          ])),
        ),
      ),
    );
  }

  Future<void> _doRestore(CollectionProvider col, String raw) async {
    try {
      final n = await restoreBackup(col, jsonDecode(raw));
      final parts = [
        if (n.sets > 0) '${n.sets} set${n.sets != 1 ? "s" : ""}',
        if (n.wishlist > 0) '${n.wishlist} on your wishlist',
        if (n.minifigs > 0) '${n.minifigs} minifig${n.minifigs != 1 ? "s" : ""}',
        if (n.checks > 0)
          '${n.checks} parts check${n.checks != 1 ? "s" : ""}',
      ];
      _snack(parts.isEmpty ? 'Nothing to restore in that backup'
          : 'Restored ${parts.join(', ')}');
    } catch (_) {
      _snack('That doesn\'t look like a valid backup');
    }
  }

  void _showAbout(BrikStaxColors bt) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: bt.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: bt.cardBorder, width: BT.bw),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SheetHandle(),
            const SizedBox(height: 14),
            Row(children: [
              Text('BrikStax',
                  style: BT.display(size: 26, color: bt.tx)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: BT.c.primary,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: BT.c.hairline, width: BT.bw),
                ),
                child: FutureBuilder<PackageInfo>(
                  future: PackageInfo.fromPlatform(),
                  builder: (_, snap) => Text(
                      snap.hasData
                          ? 'v${snap.data!.version} (${snap.data!.buildNumber})'
                          : '',
                      style: BT.mono(size: 10, color: BT.c.onPrimary)),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            Text(
              'Track every brick. Manage your LEGO collection, follow market '
              'values, and grow your minifig avatar as you collect.',
              style: BT.mono(size: 11, color: bt.tx2),
            ),
            const SizedBox(height: 18),
            Text('DATA SOURCES', style: BT.mono(size: 9, color: bt.tx3)),
            const SizedBox(height: 6),
            Text(
              'Set data from BrickSet and Rebrickable. Market estimates from '
              'eBay sold listings. Exchange rates from Frankfurter. LEGO® is a trademark of the LEGO Group, '
              'which does not sponsor or endorse this app.',
              style: BT.mono(size: 10, color: bt.tx2),
            ),
            const SizedBox(height: 18),
            Text('LINKS', style: BT.mono(size: 9, color: bt.tx3)),
            const SizedBox(height: 8),
            _aboutLink(bt, 'Privacy policy',
                () => _openUrl(_kPrivacyPolicy, 'privacy policy')),
            _aboutLink(bt, 'Terms of service',
                () => _openUrl(_kTermsOfService, 'terms')),
            _aboutLink(bt, 'Send feedback',
                () => _openUrl(_kFeedbackForm, 'feedback form')),
          ])),
        ),
      ),
    );
  }

  Widget _aboutLink(BrikStaxColors bt, String label, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(children: [
            Text(label, style: BT.body(size: 13, color: bt.tx)),
            const Spacer(),
            Icon(Icons.open_in_new, size: 14, color: bt.txMuted),
          ]),
        ),
      );

  // ── UI builders ──────────────────────────────────────────────────────────

  SliverToBoxAdapter _header(BrikStaxColors bt, String title) =>
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
          child: Text(title.toUpperCase(),
              style: BT.mono(size: 9, color: bt.tx3)),
        ),
      );

  SliverToBoxAdapter _tile(
    BrikStaxColors bt, {
    required IconData icon,
    required Color bg,
    required Color iconColor,
    required String title,
    required String sub,
    VoidCallback? onTap,
    bool busy = false,
    double? progress,
    String? value,
  }) =>
      SliverToBoxAdapter(
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
            decoration: BoxDecoration(
              color: bt.cardBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: onTap != null ? bt.cardBorder : bt.surface2,
                  width: BT.bw),
            ),
            child: Row(children: [
              Container(
                width: 38, height: 38,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: BT.c.hairline, width: BT.bw),
                ),
                child: Icon(icon, color: iconColor, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: BT.body(size: 14,
                    color: onTap != null ? bt.tx : bt.txMuted)),
                Text(sub, style: BT.mono(size: 9,
                    color: onTap != null ? bt.tx3 : bt.txMuted)),
              ])),
              if (value != null)
                Padding(padding: const EdgeInsets.only(left: 8, right: 4),
                    child: Text(value, style: BT.body(size: 14,
                        color: bt.primary))),
              if (busy)
                SizedBox(
                  width: 20, height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    value: progress,
                    valueColor: AlwaysStoppedAnimation(iconColor),
                  ),
                )
              else
                Icon(Icons.chevron_right,
                    color: onTap != null ? bt.txMuted : bt.surface2,
                    size: 18),
            ]),
          ),
        ),
      );
}

// ── Daily Five reminder opt-in (real, non-dev-gated) ────────────────────────
// Entirely local notifications -- no Firebase, no server round-trip, so
// this ships for every user from the start (unlike push/FCM, which has no
// Settings UI at all now -- see push_service.dart's header comment).
// Turning it on schedules today's reminder immediately (if today's
// tasks aren't already done); LocalNotificationService itself handles
// canceling it the moment they are, from DailyFiveService.markDone/the
// daily claim, not from anything in this widget.
class _DailyReminderOptIn extends StatefulWidget {
  const _DailyReminderOptIn();
  @override State<_DailyReminderOptIn> createState() => _DailyReminderOptInState();
}

class _DailyReminderOptInState extends State<_DailyReminderOptIn> {
  final _svc = LocalNotificationService.instance;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _svc.addListener(_onChange);
  }

  @override
  void dispose() {
    _svc.removeListener(_onChange);
    super.dispose();
  }

  void _onChange() { if (mounted) setState(() {}); }

  Future<void> _toggle(bool value) async {
    setState(() => _busy = true);
    await _svc.setOptedIn(value);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Material(
        color: bt.cardBg,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: bt.cardBorder, width: BT.bw),
        ),
        child: SwitchListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 14),
          activeTrackColor: bt.primary,
          inactiveThumbColor: bt.tx2,
          inactiveTrackColor: bt.surfaceElevated,
          trackOutlineColor: WidgetStatePropertyAll(bt.hairline),
          title: Text('Remind me about the Daily Five',
              style: BT.body(size: 14, weight: FontWeight.w700, color: bt.tx)),
          subtitle: Text(
            _svc.optedIn
                ? 'On — a nudge in the evening if today\'s 5 aren\'t done yet.'
                : 'A gentle evening nudge, only if you haven\'t checked in yet today.',
            style: BT.mono(size: 9, color: bt.tx3),
          ),
          value: _svc.optedIn,
          onChanged: _busy ? null : _toggle,
        ),
      ),
    );
  }
}

// ── Dev-mode-only eBay API usage counter ──────────────────────────────────────
// Shows current month's real RapidAPI call count against the 1350 cap.
// Only visible when dev mode is on (magic set 041793) — not shown to
// regular users, since it's an internal cost-monitoring detail.
class _EbayUsageTile extends StatefulWidget {
  const _EbayUsageTile();
  @override State<_EbayUsageTile> createState() => _EbayUsageTileState();
}

class _EbayUsageTileState extends State<_EbayUsageTile> {
  int? _calls;
  int? _cap;
  bool _loading = true;
  String? _error;

  static const _workerUrl =
      'https://brikstax-worker.paul-olsen1684.workers.dev';

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() { _loading = true; _error = null; });
    try {
      final res = await http.get(Uri.parse('$_workerUrl/ebay/usage'))
          .timeout(const Duration(seconds: 8));
      if (!mounted) return;
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        setState(() {
          _calls = data['calls'] as int?;
          _cap   = data['cap'] as int?;
        });
      } else {
        setState(() => _error = 'Error ${res.statusCode}');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Couldn\'t reach the Worker');
    }
    if (!mounted) return;
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    final pct = (_calls != null && _cap != null && _cap! > 0)
        ? _calls! / _cap!
        : null;
    final nearCap = pct != null && pct >= 0.9;

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      decoration: BoxDecoration(
        color: bt.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: nearCap ? BT.c.negative : bt.cardBorder, width: BT.bw),
      ),
      child: Row(children: [
        Container(
          width: 38, height: 38,
          decoration: BoxDecoration(
            color: nearCap ? BT.c.tint(BT.c.negative) : bt.surface2,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: BT.c.hairline, width: BT.bw),
          ),
          child: Icon(Icons.api, size: 18,
              color: nearCap ? BT.c.negative : bt.tx2),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('eBay API usage (this month)',
              style: BT.body(size: 14, color: bt.tx)),
          if (_loading)
            Text('Loading…', style: BT.mono(size: 9, color: bt.tx3))
          else if (_error != null)
            Text(_error!, style: BT.mono(size: 9, color: BT.c.negative))
          else
            Text('$_calls / $_cap calls used',
                style: BT.mono(size: 9,
                    color: nearCap ? BT.c.negative : bt.tx3)),
        ])),
        GestureDetector(
          onTap: _fetch,
          child: Icon(Icons.refresh, color: bt.txMuted, size: 18),
        ),
      ]),
    );
  }
}

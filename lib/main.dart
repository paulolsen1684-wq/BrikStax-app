// lib/main.dart — BrikStax
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'modules/avatar/avatar_module.dart';
import 'modules/avatar/services/hidden_theme_service.dart';
import 'modules/avatar/services/dev_mode.dart';
import 'modules/avatar/services/daily_five_service.dart';
import 'providers/collection.dart';
import 'services/wishlist_service.dart';
import 'services/minifig_service.dart';
import 'modules/community/services/community_service.dart';
import 'services/feature_flag_service.dart';
import 'services/device_identity.dart';
import 'services/first_steps_service.dart';
import 'services/invite_service.dart';
import 'services/login_event_service.dart';
import 'screens/invite_screen.dart';
import 'screens/market_shell.dart';
import 'screens/scanner.dart';
import 'screens/set_lookup_screen.dart';
import 'screens/set_detail.dart';
import 'services/theme_service.dart';
import 'utils/brik_page_route.dart';
import 'services/widget_service.dart';
import 'services/deep_link_service.dart';
import 'services/local_notification_service.dart';
import 'services/whats_new_service.dart';
import 'services/push_service.dart';
import 'widgets/loading_screen.dart';
import 'widgets/whats_new_popup.dart';
import 'services/currency_service.dart';

/// Flip to false to hide the Wishlist tab everywhere. Single source of truth.
const bool kWishlistEnabled = true;
/// Flip to false to hide the Community tab everywhere.
const bool kCommunityEnabled = true;

// Sentry project DSN — paste yours from sentry.io (Settings → Client Keys).
// A DSN isn't a secret (it's a write-only client identifier, same trust
// level as the Rebrickable/BrickSet keys already embedded elsewhere in this
// app) so it's fine committed here. Left blank, Sentry's SDK silently
// no-ops instead of erroring — safe to ship as-is until a real value lands.
const String _kSentryDsn =
    'https://0160da363ec184032237bdb7866495a4@o4511775363825664.ingest.us.sentry.io/4511775367168000';

void main() async {
  await SentryFlutter.init(
    (options) {
      options.dsn = _kSentryDsn;
      options.environment = kReleaseMode ? 'production' : 'debug';
    },
    appRunner: () async {
      WidgetsFlutterBinding.ensureInitialized();
      SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

      // The logo draws straight away; everything else loads behind it.
      final collection = CollectionProvider();
      runApp(LoadingGate(
        ready: _load(collection),
        builder: (_) => MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: collection),
            ChangeNotifierProvider.value(value: WishlistService.instance),
            ChangeNotifierProvider.value(value: CommunityService.instance),
            ChangeNotifierProvider.value(value: MinifigService.instance),
          ],
          child: const BrikStaxApp(),
        ),
      ));
    },
  );
}

/// Never fails: a broken service is reported, and the app opens without it
/// instead of staying on the loading screen. The services don't need each
/// other, so they load together; one after another took several seconds.
Future<void> _load(CollectionProvider collection) async {
  try {
    final loot = LootService.instance.init();
    await Future.wait([
      AchievementService.instance.init(),
      loot,
      DevMode.instance.init(),
      _loadDailyFive(loot),
      HiddenThemeService.instance.init(),
      WishlistService.instance.init(),
      MinifigService.instance.init(),
      ThemeService.instance.init(),
      FeatureFlagService.instance.init(),
      DeviceIdentity.instance.init(),
      WhatsNewService.instance.init(),
      LoginEventService.instance.init(),
      InviteService.instance.init(),
      FirstStepsService.instance.init(),
      CurrencyService.instance.init(),
    ]);
  } catch (e, stack) {
    await Sentry.captureException(e, stackTrace: stack);
  }
  await collection.init(); // whatever happened above, the sets must load
}

/// The evening reminder is scheduled from what's already done today. It is
/// on the device only, and does nothing unless turned on in Settings.
Future<void> _loadDailyFive(Future<void> loot) async {
  await loot; // knows if today's brick is claimed
  await DailyFiveService.instance.init();
  await LocalNotificationService.instance.init();
  await LocalNotificationService.instance.restoreOptedIn();
}

class BrikStaxApp extends StatelessWidget {
  const BrikStaxApp({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: ThemeService.instance,
    builder: (_, __) {
      final svc = ThemeService.instance;
      return MaterialApp(
        title: 'BrikStax',
        debugShowCheckedModeBanner: false,
        theme: svc.activeTheme,
        home: const _Shell(),
      );
    },
  );
}

class _Shell extends StatefulWidget {
  const _Shell();
  @override State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> {
  @override
  void initState() {
    super.initState();
    _checkWidgetLaunch();
    _initDeepLinks();
    _checkWhatsNew();
    InviteService.instance.checkFriends();
    // Silent, automatic push activation -- no Settings toggle, see
    // push_service.dart's header comment. Safe to fire-and-forget on every
    // launch: gated behind DevMode/FeatureFlagService internally, so this
    // is a cheap no-op for the vast majority of users until the server
    // flag is flipped on.
    PushService.instance.maybeAutoActivate(DeviceIdentity.instance.id);
  }

  // One-time "What's New" intro popup -- a version can have any number of
  // published quests (see whats_new_service.dart), each shown exactly
  // once, oldest-unseen-first, one per launch rather than all stacked in
  // the same session. Never again once markIntroSeen() (called inside
  // WhatsNewPopup.show itself) has recorded that specific quest's id. A
  // quest still in progress on a later launch is surfaced by
  // widgets/whats_new_banner.dart on the Dashboard instead of re-showing
  // this popup every time. Runs after the widget launch/deep-link checks
  // above so a scan/lookup/set-detail redirect from a home-screen widget
  // still takes priority over an announcement popping up mid-navigation.
  void _checkWhatsNew() {
    final entry = WhatsNewService.instance.nextUnseenEntry;
    if (entry == null || !mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) WhatsNewPopup.show(context, entry);
    });
  }

  /// Initialize deep link listener for ongoing widget navigation during app lifetime.
  void _initDeepLinks() {
    DeepLinkService.instance.init(
      onScan: _goToScanner,
      onLookup: _goToSetLookup,
      onSetDetail: _goToSetDetail,
      onInvite: _enterFriendCode,
    );
  }

  void _enterFriendCode(String code) {
    if (mounted && InviteService.instance.enabled) {
      FriendCodeSheet.show(context, code: code);
    }
  }

  void _goToScanner() {
    if (mounted) {
      Navigator.push(context, BrikPageRoute(page: const ScannerScreen()));
    }
  }

  void _goToSetLookup() {
    if (mounted) {
      Navigator.push(context, BrikPageRoute(page: const SetLookupScreen()));
    }
  }

  void _goToSetDetail(String setNum) {
    if (mounted) {
      final collection = context.read<CollectionProvider>();
      final sets = collection.sets.where((s) => s.num == setNum).toList();
      final screen = sets.isNotEmpty
          ? SetDetailScreen(setId: sets.first.id)
          : SetLookupScreen(initialNum: setNum);
      Navigator.push(context, BrikPageRoute(page: screen));
    }
  }

  // If the app was opened via the home screen widget's "Scan" button
  // (brikstax://scan), jump straight to the scanner instead of landing
  // on the normal Dashboard start.
  Future<void> _checkWidgetLaunch() async {
    final fromScanWidget = await WidgetService.instance.launchedFromScanWidget();
    final fromLookupWidget = await WidgetService.instance.launchedFromLookupWidget();
    final setNum = await WidgetService.instance.launchedFromSetWidget();

    if ((fromScanWidget || fromLookupWidget || setNum != null) && mounted) {
      // Wait for the first frame so Navigator/context are fully ready.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Widget screen;
          if (fromScanWidget) {
            screen = const ScannerScreen();
          } else if (fromLookupWidget) {
            screen = const SetLookupScreen();
          } else {
            // setNum is not null — find the set in the collection by number
            final collection = context.read<CollectionProvider>();
            final sets = collection.sets.where((s) => s.num == setNum).toList();
            screen = sets.isNotEmpty
                ? SetDetailScreen(setId: sets.first.id)
                : SetLookupScreen(initialNum: setNum);
          }
          Navigator.push(context, BrikPageRoute(page: screen));
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) => const MarketShell(
      wishlist: kWishlistEnabled, community: kCommunityEnabled);
}

// lib/screens/market_shell.dart — Concept 2 bottom navigation (2026-12-18).
//
// Replaces main.dart's classic shell whenever the active theme is `flat`:
// Dashboard / Inventory / The Den / Community / Deals. Wishlist lives inside
// Inventory, Tools opens from the header gear, and Scan is a button on both
// Dashboard and Inventory.
import 'package:flutter/material.dart';
import '../modules/avatar/widgets/brick_den.dart';
import '../theme/app_themes.dart';
import '../theme/tokens.dart';
import 'community_feed_screen.dart';
import 'deal_history_screen.dart';
import 'market_dashboard.dart';
import 'market_inventory.dart';

enum MarketTab {
  dashboard('Dashboard', Icons.home_outlined, Icons.home_rounded),
  inventory('Inventory', Icons.inventory_2_outlined, Icons.inventory_2_rounded),
  den('The Den', Icons.account_circle_outlined, Icons.account_circle_rounded),
  community('Community', Icons.photo_library_outlined,
      Icons.photo_library_rounded),
  deals('Deals', Icons.sell_outlined, Icons.sell_rounded);

  final String label;
  final IconData icon, activeIcon;
  const MarketTab(this.label, this.icon, this.activeIcon);
}

class MarketShell extends StatefulWidget {
  final bool wishlist, community;
  const MarketShell({super.key, this.wishlist = true, this.community = true});

  /// Switches tab from inside the shell. False if [context] isn't in it
  /// (e.g. a pushed screen), so callers can fall back to a push.
  static bool go(BuildContext context, MarketTab tab) {
    final shell = context.findAncestorStateOfType<_MarketShellState>();
    shell?._select(tab);
    return shell != null;
  }

  @override State<MarketShell> createState() => _MarketShellState();
}

class _MarketShellState extends State<MarketShell> {
  MarketTab _tab = MarketTab.dashboard;

  // Tabs are built on first visit, then kept alive. The Den photographs
  // itself for the home-screen widget as it mounts, and Community/Deals
  // fetch, so none of them should mount behind the Dashboard.
  final _visited = {MarketTab.dashboard};

  void _select(MarketTab t) => setState(() {
        _tab = t;
        _visited.add(t);
      });

  Widget _screen(MarketTab t) => switch (t) {
        MarketTab.dashboard => const MarketDashboard(),
        MarketTab.inventory => MarketInventory(wishlist: widget.wishlist),
        MarketTab.den       => const BrickDenScreen(),
        MarketTab.community => const CommunityFeedScreen(),
        MarketTab.deals     => const DealHistoryScreen(),
      };

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    final tabs = [
      for (final t in MarketTab.values)
        if (t != MarketTab.community || widget.community) t,
    ];
    return PopScope(
      // Back from any other tab returns to the Dashboard before exiting.
      canPop: _tab == MarketTab.dashboard,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _select(MarketTab.dashboard);
      },
      child: Scaffold(
        backgroundColor: bt.surface,
        body: IndexedStack(index: tabs.indexOf(_tab), children: [
          for (final t in tabs)
            // Pauses the Den's animation while another tab is showing.
            TickerMode(enabled: t == _tab, child: _visited.contains(t)
                ? _screen(t) : const SizedBox.shrink()),
        ]),
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            color: bt.navBg,
            border: Border(top: BorderSide(color: bt.hairline)),
          ),
          child: SafeArea(
            top: false,
            child: SizedBox(height: 64, child: Row(children: [
              for (final t in tabs)
                Expanded(child: _NavItem(tab: t, active: t == _tab,
                    onTap: () => _select(t))),
            ])),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final MarketTab tab;
  final bool active;
  final VoidCallback onTap;
  const _NavItem({required this.tab, required this.active,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    final c = active ? bt.primary : bt.tx2;
    return Semantics(
      button: true, selected: active, label: tab.label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(width: 2,
                color: active ? bt.primary : bt.primary.withValues(alpha: 0))),
            gradient: LinearGradient(
              begin: Alignment.topCenter, end: Alignment.bottomCenter,
              colors: [bt.primary.withValues(alpha: active ? .16 : 0),
                bt.primary.withValues(alpha: 0)],
            ),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(active ? tab.activeIcon : tab.icon, color: c, size: 24),
            const SizedBox(height: 4),
            FittedBox(fit: BoxFit.scaleDown, child: Text(tab.label, maxLines: 1,
                style: BrikType.ui(size: 11, color: c,
                    weight: active ? FontWeight.w600 : FontWeight.w500))),
          ]),
        ),
      ),
    );
  }
}

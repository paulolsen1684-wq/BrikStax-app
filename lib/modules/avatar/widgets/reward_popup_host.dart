// lib/modules/avatar/widgets/reward_popup_host.dart
//
// Shows earned achievements and bundles as popups, one after another. Both
// dashboards wrap something in this. One at a time matters: restoring a
// backup can earn a dozen rewards at once, and they used to open as a stack
// of dialogs on top of each other.
import 'package:flutter/material.dart';
import '../../../screens/invite_screen.dart';
import '../../../services/invite_service.dart';
import '../services/achievement_service.dart';
import '../services/loot_service.dart';
import 'achievement_popup.dart';
import 'bundle_popup.dart';
import 'market_rewards.dart';
import '../data/trophy_sets.dart';

class RewardPopupHost extends StatefulWidget {
  final Widget child;
  const RewardPopupHost({super.key, required this.child});
  @override State<RewardPopupHost> createState() => _RewardPopupHostState();
}

class _RewardPopupHostState extends State<RewardPopupHost> {
  final _achievements = AchievementService.instance;
  final _loot = LootService.instance;
  final _invites = InviteService.instance;
  bool _showing = false;

  @override
  void initState() {
    super.initState();
    _achievements.addListener(_onChange);
    _loot.addListener(_onChange);
    _invites.addListener(_onChange);
    _onChange(); // anything earned before this screen was built
  }

  @override
  void dispose() {
    _achievements.removeListener(_onChange);
    _loot.removeListener(_onChange);
    _invites.removeListener(_onChange);
    super.dispose();
  }

  bool get _hasPending =>
      _achievements.pendingUnlocks.isNotEmpty ||
      _achievements.pendingPieces.isNotEmpty ||
      _invites.pending.isNotEmpty ||
      _loot.pendingBundles.isNotEmpty;

  void _onChange() {
    if (_showing || !mounted || !_hasPending) return;
    _showing = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _showAll());
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _showAll() async {
    try {
      while (mounted && _hasPending) {
        final ids = _achievements.pendingUnlocks;
        if (ids.isNotEmpty) {
          _achievements.dismissUnlock(ids.first);
          await AchievementPopup.show(context, ids.first, _achievements.state);
        } else if (_achievements.pendingPieces.isNotEmpty) {
          final id = _achievements.pendingPieces.first;
          _achievements.dismissPiece(id);
          await MarketReveal.show(context, id,
              reason: '${trophyPieceById[id]!.trophy} reward');
        } else if (_invites.pending.isNotEmpty) {
          final reward = _invites.pending.first;
          _invites.dismiss(reward);
          await InviteRewardScreen.show(context, reward);
        } else {
          final bundle = _loot.pendingBundles.first;
          await BundlePopup.show(context, bundle);
          // Closed without choosing (the back button): still hand it over,
          // or the same popup would come straight back.
          await _loot.unlockBundle(bundle.id);
        }
      }
    } finally {
      _showing = false;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

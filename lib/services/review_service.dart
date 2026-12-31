// lib/services/review_service.dart
// Shows the phone's own rating pop-up after good news: a set was just added or
// prices just updated, and the collection is worth more than it cost.
//
// Apple and Google decide whether it really appears (Apple allows three a
// year, and never in TestFlight), and never say if it did. So don't put a
// button on this, don't ask "do you like the app?" first, and never pay for a
// rating: store rules.
import 'package:in_app_review/in_app_review.dart';
import '../models/lego_set.dart';
import 'storage.dart';

class ReviewService {
  ReviewService._();
  static final instance = ReviewService._();

  static const _kAsked = 'review_asked_at';
  static const minSets = 5, minDays = 3, daysBetween = 120;
  bool _busy = false;

  static bool shouldAsk(List<LegoSet> sets, DateTime? lastAsked, DateTime now) {
    if (sets.length < minSets) return false;
    if ((gainOf(sets)?.amount ?? 0) <= 0) return false;
    final first = sets.map((s) => s.addedAt)
        .reduce((a, b) => a.isBefore(b) ? a : b);
    if (now.difference(first).inDays < minDays) return false;
    return lastAsked == null || now.difference(lastAsked).inDays >= daysBetween;
  }

  Future<void> maybeAsk(List<LegoSet> sets, Storage storage) async {
    if (_busy) return;
    _busy = true;
    try {
      final at = int.tryParse(await storage.getPref(_kAsked) ?? '');
      final now = DateTime.now();
      final last = at == null ? null : DateTime.fromMillisecondsSinceEpoch(at);
      if (!shouldAsk(sets, last, now)) return;
      // Let the "Added!" burst finish first.
      await Future.delayed(const Duration(seconds: 2));
      if (!await InAppReview.instance.isAvailable()) return;
      await storage.setPref(_kAsked, '${now.millisecondsSinceEpoch}');
      await InAppReview.instance.requestReview();
    } catch (_) {
      // A rating is never worth an error message.
    } finally {
      _busy = false;
    }
  }
}

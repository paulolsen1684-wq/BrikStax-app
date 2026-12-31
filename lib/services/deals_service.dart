// lib/services/deals_service.dart
// Fetches the curated Deal-of-the-Day list from the BrikStax Worker (/deals),
// caches it in memory for the session, and filters out expired deals.
// Deals carry affiliate links — the UI shows an "Affiliate" disclosure tag.
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'wishlist_service.dart';

class Deal {
  final String  id;
  final String  title;
  final String? setNum;
  final double? retailPrice;
  final double? dealPrice;
  final String? retailer;
  final String  url;          // affiliate link
  final String? imageUrl;
  final DateTime? expires;
  final bool    featured;
  final String? note;

  const Deal({
    required this.id,
    required this.title,
    required this.url,
    this.setNum,
    this.retailPrice,
    this.dealPrice,
    this.retailer,
    this.imageUrl,
    this.expires,
    this.featured = false,
    this.note,
  });

  /// Percent off, or null if prices missing.
  int? get percentOff {
    if (retailPrice == null || dealPrice == null || retailPrice == 0) return null;
    final pct = (1 - dealPrice! / retailPrice!) * 100;
    return pct.round();
  }

  /// Dollars off the original price, or null when it isn't below it.
  double? get saved {
    final off = (retailPrice ?? 0) - (dealPrice ?? double.infinity);
    return off > 0 ? off : null;
  }

  /// `expires` is only a date, so the deal lasts until that day is over.
  bool get isExpired => expires != null &&
      DateTime.now().isAfter(expires!.add(const Duration(days: 1)));

  /// The set this deal is for. Many deals only name it in their title, where
  /// "1513-Piece" and the like are not set numbers.
  Set<String> get setNums => setNum != null && setNum!.trim().isNotEmpty
      ? {setNum!.trim().replaceFirst(RegExp(r'-1$'), '')}
      : {for (final m in _inTitle.allMatches(title)) m[1]!};
  static final _inTitle = RegExp(
      r'(?<![\d.,$])(\d{4,7})(?![\d.,]*\d)(?!\s*-?\s*(?:pcs?|pieces?)\b)',
      caseSensitive: false);

  bool get onWishlist => setNums.any(WishlistService.instance.contains);

  /// Deals on wished sets first, otherwise in the order given.
  static List<Deal> wishedFirst(List<Deal> deals) => [
    ...deals.where((d) => d.onWishlist),
    ...deals.where((d) => !d.onWishlist),
  ];

  factory Deal.fromJson(Map<String, dynamic> j) => Deal(
    id:          j['id']          as String? ?? '',
    title:       j['title']       as String? ?? 'LEGO Deal',
    setNum:      j['setNum']      as String?,
    retailPrice: (j['retailPrice'] as num?)?.toDouble(),
    dealPrice:   (j['dealPrice']   as num?)?.toDouble(),
    retailer:    j['retailer']    as String?,
    url:         (j['url'] as String? ?? '').replaceAll('&amp;', '&'),
    imageUrl:    j['imageUrl']    as String?,
    expires:     DateTime.tryParse(j['expires'] as String? ?? ''),
    featured:    j['featured']    as bool? ?? false,
    note:        j['note']        as String?,
  );
}

class DealsService {
  DealsService._();
  static final instance = DealsService._();

  // Same Worker as eBay/barcode, /deals path.
  static const String _endpoint =
      'https://brikstax-worker.paul-olsen1684.workers.dev/deals';

  List<Deal>? _cache;
  DateTime?   _fetchedAt;

  /// Returns non-expired deals. Cached for the session (refreshes after 6h).
  /// With [force], a failure throws, so the caller can say so.
  Future<List<Deal>> fetch({bool force = false}) async {
    final fresh = _fetchedAt != null &&
        DateTime.now().difference(_fetchedAt!).inHours < 6;
    if (!force && _cache != null && fresh) return _cache!;

    try {
      final res = await http
          .get(Uri.parse(_endpoint))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) {
        throw Exception('Deals error ${res.statusCode}');
      }

      final data  = jsonDecode(res.body) as Map<String, dynamic>;
      final raw   = (data['deals'] as List?) ?? [];
      final deals = raw
          .map((e) => Deal.fromJson(e as Map<String, dynamic>))
          .where((d) => !d.isExpired && d.url.isNotEmpty)
          .toList();

      _cache = deals;
      _fetchedAt = DateTime.now();
      return deals;
    } catch (_) {
      if (force) rethrow;
      return _cache ?? [];
    }
  }

  /// Deal of the Day = the newest live deal, or the newest one for a set on
  /// the wishlist. Used
  /// to prioritize `featured` first (server-sorted that way), which meant a
  /// deal marked featured could bury a newer post indefinitely -- per user
  /// feedback, "most recent" is simpler and more predictable, so this now
  /// just takes the list's first entry (server sorts by created_at DESC).
  /// `featured` is still in the model/API for deal_history_screen.dart's
  /// badge, it just no longer affects which one shows here.
  Future<Deal?> latest() async {
    final all = await fetch();
    return all.isEmpty ? null : Deal.wishedFirst(all).first;
  }
}

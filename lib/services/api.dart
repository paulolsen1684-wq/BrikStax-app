// lib/services/api.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'constants.dart';
import 'storage.dart';
import '../models/brickset_extras.dart';
import '../models/checker_part.dart';
import '../models/merge_part.dart';

class Api {
  Api._();
  static final Api instance = Api._();

  final _client = http.Client();

  // ── Helpers ────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>?> _get(Uri uri,
      {Map<String, String>? headers}) async {
    try {
      final r = await _client
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 12));
      if (r.statusCode != 200) return null;
      return jsonDecode(r.body) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  // ── Rebrickable ────────────────────────────────────────────────────────────

  /// Full set details including image, pieces, year, theme_id
  Future<Map<String, dynamic>?> fetchSet(String num) async {
    final sn = num.contains('-') ? num : '$num-1';
    final d = await _get(
      Uri.parse('https://rebrickable.com/api/v3/lego/sets/$sn/'),
      headers: {'Authorization': 'key ${K.rbKey}'},
    );
    if (d == null) return null;

    // Resolve theme name
    final themeId = d['theme_id'] as int?;
    if (themeId != null) {
      final name = await resolveTheme(themeId);
      if (name != null) d['theme_name'] = name;
    }
    return d;
  }

  /// Every part in a set, as Rebrickable lists it. Asked directly, like the
  /// rest of this section: since December 2026 Rebrickable's firewall blocks
  /// our Worker, which is what the parts tools used to go through.
  /// Null `rows` means it failed; `notFound` says whether the number is wrong.
  Future<({List<Map<String, dynamic>>? rows, bool notFound})> _setParts(
      String setNum) async {
    final sn = setNum.contains('-') ? setNum : '$setNum-1';
    final rows = <Map<String, dynamic>>[];
    String? next = 'https://rebrickable.com/api/v3/lego/sets/$sn/parts/'
        '?page_size=1000&inc_minifig_parts=1';
    var retries = 0;
    while (next != null) {
      try {
        final r = await _client.get(Uri.parse(next),
            headers: {'Authorization': 'key ${K.rbKey}'})
            .timeout(const Duration(seconds: 20));
        if (r.statusCode == 429 && retries++ < 3) { // asked too fast
          await Future.delayed(Duration(seconds: 2 * retries));
          continue;
        }
        if (r.statusCode != 200) {
          return (rows: null, notFound: r.statusCode == 404);
        }
        final d = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
        rows.addAll((d['results'] as List).cast<Map<String, dynamic>>());
        next = d['next'] as String?;
      } catch (_) {
        return (rows: null, notFound: false);
      }
    }
    return (rows: rows, notFound: rows.isEmpty);
  }

  /// The piece checklist for the Parts Checker. `set` is null on failure.
  Future<({CheckerSetInfo? set, List<CheckerPart> parts, bool notFound})>
      fetchPartsChecklist(String num) async {
    final sn = num.contains('-') ? num : '$num-1';
    final (:rows, :notFound) = await _setParts(sn);
    if (rows == null || rows.isEmpty) {
      return (set: null, parts: const <CheckerPart>[], notFound: notFound);
    }
    final info = await _get(
        Uri.parse('https://rebrickable.com/api/v3/lego/sets/$sn/'),
        headers: {'Authorization': 'key ${K.rbKey}'});
    return (
      set: CheckerSetInfo(
        num: sn.replaceFirst(RegExp(r'-1$'), ''), // as sets are stored
        name: info?['name'] as String? ?? 'Set $num',
        year: info?['year'] as int?,
        numParts: info?['num_parts'] as int?,
        imgUrl: info?['set_img_url'] as String?,
      ),
      parts: checkerPartsFrom(rows),
      notFound: false,
    );
  }

  /// Merges up to 20 official sets' piece lists into one. Sets that can't be
  /// loaded are named in `warnings`; it only fails if none could be.
  Future<MergeResult> mergeParts(List<String> setNums) async {
    final all = <Map<String, dynamic>>[];
    final warnings = <String>[];
    var loaded = 0;
    for (final num in setNums.toSet()) {
      if (num.toLowerCase().startsWith('moc')) {
        warnings.add('"$num" is a MOC. Only official set numbers work.');
        continue;
      }
      // Rebrickable allows about one request a second.
      if (loaded + warnings.length > 0) {
        await Future.delayed(const Duration(milliseconds: 1100));
      }
      final (:rows, :notFound) = await _setParts(num);
      if (rows == null || rows.isEmpty) {
        warnings.add(notFound ? 'No parts found for "$num". Check the number.'
            : 'Couldn\'t load "$num". Try again in a moment.');
      } else {
        loaded++;
        all.addAll(rows);
      }
    }
    if (loaded == 0) {
      return MergeResult.failure(warnings.join('\n'), warnings: warnings);
    }
    return MergeResult.success(parts: mergePartsFrom(all), setCount: loaded,
        warnings: warnings);
  }

  /// Resolve theme_id → full name (e.g. 246 → "Star Wars > UCS"). Public
  /// (not just fetchSet's own internal helper) so importFromRebrickable can
  /// resolve theme_id -> name for bulk-imported sets too -- see
  /// CollectionProvider.importFromRebrickable's own comment for why that
  /// matters.
  Future<String?> resolveTheme(int themeId) async {
    // Check DB cache first
    final cached = await Storage.instance.getCachedTheme(themeId);
    if (cached != null) return cached;

    // Fetch from Rebrickable
    final d = await _get(
      Uri.parse('https://rebrickable.com/api/v3/lego/themes/$themeId/'),
      headers: {'Authorization': 'key ${K.rbKey}'},
    );
    if (d == null) return null;

    String name = d['name'] as String? ?? '';
    final parentId = d['parent_id'] as int?;

    // Recurse to get parent (e.g. "Star Wars" for subtheme "UCS")
    if (parentId != null && parentId != themeId) {
      final parentName = await resolveTheme(parentId);
      if (parentName != null && parentName != name) {
        name = '$parentName > $name';
      }
    }

    if (name.isNotEmpty) {
      await Storage.instance.cacheTheme(themeId, name);
    }
    return name.isNotEmpty ? name : null;
  }

  /// Paginated user collection import
  Future<List<Map<String, dynamic>>> fetchUserCollection(String token) async {
    final results = <Map<String, dynamic>>[];
    int page = 1;
    while (true) {
      final d = await _get(
        Uri.parse(
          'https://rebrickable.com/api/v3/users/$token/sets/'
          '?page=$page&page_size=100',
        ),
        headers: {'Authorization': 'key ${K.rbKey}'},
      );
      // A wrong token or a lost connection isn't an empty collection.
      if (d == null) throw const ApiException('import_failed');
      final items = d['results'] as List? ?? [];
      for (final item in items) {
        final setData = (item['set'] ?? item) as Map<String, dynamic>;
        setData['_qty'] = item['quantity'] ?? 1;
        results.add(setData);
      }
      if (d['next'] == null) break;
      page++;
    }
    return results;
  }

  // ── Rebrickable minifigs ───────────────────────────────────────────────────
  // Catalog/identity data only -- free, embedded key, no gating needed
  // (unlike fetchMinifigValue below, which is scarce and Worker-proxied).

  /// Every minifig that comes in a given set. Paginated like
  /// fetchUserCollection, though sets rarely have more than a handful.
  Future<List<Map<String, dynamic>>> fetchSetMinifigs(String setNum) async {
    final sn = setNum.contains('-') ? setNum : '$setNum-1';
    final results = <Map<String, dynamic>>[];
    String? nextUrl =
        'https://rebrickable.com/api/v3/lego/sets/$sn/minifigs/?page_size=50';
    while (nextUrl != null) {
      final d = await _get(Uri.parse(nextUrl),
          headers: {'Authorization': 'key ${K.rbKey}'});
      if (d == null) break;
      results.addAll(
          (d['results'] as List? ?? []).cast<Map<String, dynamic>>());
      nextUrl = d['next'] as String?;
    }
    return results;
  }

  /// Name/theme search over the whole minifig catalog -- confirmed against
  /// Rebrickable's real OpenAPI spec: `search` (free text) and
  /// `in_theme_id` both work as real query params on this endpoint (there's
  /// no min/max year for minifigs, only sets have that). Capped at one page
  /// (pageSize results) rather than paginating fully like fetchSetMinifigs
  /// -- this is a live-as-you-type search, not a bounded "everything in one
  /// set" list, so an unbounded result set isn't something a caller should
  /// ever fully consume.
  Future<List<Map<String, dynamic>>> searchMinifigs({
    String? name,
    int? themeId,
    int pageSize = 40,
  }) async {
    final params = <String, String>{'page_size': '$pageSize'};
    if (name != null && name.trim().isNotEmpty) params['search'] = name.trim();
    if (themeId != null) params['in_theme_id'] = '$themeId';
    final uri = Uri.parse('https://rebrickable.com/api/v3/lego/minifigs/')
        .replace(queryParameters: params);
    final d = await _get(uri, headers: {'Authorization': 'key ${K.rbKey}'});
    if (d == null) return const [];
    return (d['results'] as List? ?? []).cast<Map<String, dynamic>>();
  }

  /// Top-level LEGO themes only (parent_id null) -- for the minifig search
  /// screen's "Other" full-theme fallback picker, once the curated shortlist
  /// doesn't have what someone's looking for. Rebrickable's theme tree runs
  /// several hundred entries total once subthemes are included; filtering
  /// to top-level keeps this to a genuinely browsable list (~50-80 entries)
  /// rather than the whole tree.
  Future<List<Map<String, dynamic>>> fetchTopLevelThemes() async {
    final results = <Map<String, dynamic>>[];
    String? nextUrl = 'https://rebrickable.com/api/v3/lego/themes/?page_size=200';
    while (nextUrl != null) {
      final d = await _get(Uri.parse(nextUrl),
          headers: {'Authorization': 'key ${K.rbKey}'});
      if (d == null) break;
      results.addAll((d['results'] as List? ?? [])
          .cast<Map<String, dynamic>>()
          .where((t) => t['parent_id'] == null));
      nextUrl = d['next'] as String?;
    }
    results.sort((a, b) =>
        (a['name'] as String? ?? '').compareTo(b['name'] as String? ?? ''));
    return results;
  }

  // ── Minifig values via Cloudflare Worker + D1 cache ───────────────────────
  // The Worker holds the BrickEconomy bearer token server-side. Its shared
  // daily budget (100/day, 4/min real cap, enforced at 90/day here) is FAR
  // tighter than eBay's -- see handleMinifigValue in cloudflare-worker/
  // worker.js. Deliberately no `force` param (unlike fetchEbay) -- there's
  // no safe "bulk refresh" use case here, only ever call this from one
  // explicit per-minifig user action. Worker endpoint: GET
  // {workerUrl}brickeconomy/value?fig=<figNum>
  // Response: { source, value_usd, zero_result, age_hours }

  Future<Map<String, dynamic>?> fetchMinifigValue(String figNum) async {
    final endpoint = Uri.parse(
        '${K.workerUrl}brickeconomy/value?fig=${Uri.encodeComponent(figNum)}');
    try {
      final r = await _client.get(endpoint).timeout(const Duration(seconds: 15));
      if (r.statusCode == 429) throw ApiException('rate_limited');
      if (r.statusCode != 200) throw ApiException('http_${r.statusCode}');
      return jsonDecode(r.body) as Map<String, dynamic>;
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException('network_error');
    }
  }

  // ── BrickSet retail (direct call — no proxy needed) ───────────────────────

  Future<double?> fetchRetail(String num) async {
    final details = await fetchSetDetails(num);
    return details?.retail;
  }

  /// Retail price + retirement date + minifig count in one BrickSet call.
  /// exitDate comes straight from BrickSet's own `exitDate` field --
  /// verified against several known-retired sets to confirm it's a real
  /// past date once a set has actually retired (often just Dec 31 of the
  /// retirement year, not a precise day, but that's plenty precise for
  /// month-level tracking). `minifigs` (added 2026-08-18, confirmed live
  /// against a real getSets response) is a plain integer BrickSet already
  /// returns on every call this method already makes -- no extra request.
  Future<({double? retail, DateTime? exitDate, int? minifigs})?> fetchSetDetails(String num) async {
    final clean  = num.replaceAll(RegExp(r'-\d+$'), '');
    final params = jsonEncode({'setNumber': '$clean-1', 'pageSize': 1});
    final url    = Uri.parse(
      'https://brickset.com/api/v3.asmx/getSets'
      '?apiKey=${Uri.encodeComponent(K.bsKey)}'
      '&userHash='
      '&params=${Uri.encodeComponent(params)}',
    );

    try {
      final r = await _client
          .get(url)
          .timeout(const Duration(seconds: 14));
      if (r.statusCode != 200) return null;
      final body = r.body;
      final ji   = body.indexOf('{');
      if (ji < 0) return null;
      final d    = jsonDecode(body.substring(ji)) as Map<String, dynamic>;
      if (d['status'] != 'success') return null;
      final sets = d['sets'] as List?;
      if (sets == null || sets.isEmpty) return null;
      final set0 = sets[0] as Map;

      double? retail;
      final lego = set0['LEGOCom'] as Map?;
      final us   = lego?['US'] ?? lego?['us'];
      final p    = (us as Map?)?['retailPrice'] ?? us?['RetailPrice'];
      if (p != null) retail = p.toDouble();

      DateTime? exitDate;
      final exitRaw = set0['exitDate'] as String?;
      if (exitRaw != null) exitDate = DateTime.tryParse(exitRaw);

      // Not `as num?` -- this method's own `num` parameter shadows the
      // built-in num type here, so the cast would resolve to the wrong
      // thing. int.tryParse's toString() round-trip sidesteps that.
      final minifigsRaw = set0['minifigs'];
      final minifigs = minifigsRaw is int
          ? minifigsRaw
          : int.tryParse('$minifigsRaw');

      if (retail == null && exitDate == null && minifigs == null) return null;
      return (retail: retail, exitDate: exitDate, minifigs: minifigs);
    } catch (_) {
      return null;
    }
  }

  /// Instructions links, star rating, and extra gallery images -- Set
  /// Detail only, kept separate from fetchSetDetails (used more broadly,
  /// e.g. Set Lookup) since nothing else needs any of this. One getSets
  /// call to get setID/rating/counts, then up to two more calls
  /// (getInstructions2, getAdditionalImages) run in parallel, skipped
  /// entirely when their respective count is 0. Per BrickSet's own API
  /// docs ("Note that only calls to the getSets method count against key
  /// usage"), the follow-up calls don't cost anything against the daily
  /// key limit.
  Future<BrickSetExtras?> fetchSetExtras(String setNum) async {
    final clean   = setNum.replaceAll(RegExp(r'-\d+$'), '');
    final variant = '$clean-1';
    final params  = jsonEncode({'setNumber': variant, 'pageSize': 1});
    final url = Uri.parse(
      'https://brickset.com/api/v3.asmx/getSets'
      '?apiKey=${Uri.encodeComponent(K.bsKey)}'
      '&userHash='
      '&params=${Uri.encodeComponent(params)}',
    );

    Map<String, dynamic> set0;
    try {
      final r = await _client.get(url).timeout(const Duration(seconds: 14));
      if (r.statusCode != 200) return null;
      final body = r.body;
      final ji   = body.indexOf('{');
      if (ji < 0) return null;
      final d = jsonDecode(body.substring(ji)) as Map<String, dynamic>;
      if (d['status'] != 'success') return null;
      final sets = d['sets'] as List?;
      if (sets == null || sets.isEmpty) return null;
      set0 = (sets[0] as Map).cast<String, dynamic>();
    } catch (_) {
      return null;
    }

    final setId               = set0['setID'];
    final rating              = (set0['rating'] as num?)?.toDouble();
    final ratingCount         = (set0['ratingCount'] as num?)?.toInt() ?? 0;
    final reviewCount         = (set0['reviewCount'] as num?)?.toInt() ?? 0;
    final bricksetUrl         = set0['bricksetURL'] as String?;
    final instructionsCount   = (set0['instructionsCount'] as num?)?.toInt() ?? 0;
    final additionalImgCount  = (set0['additionalImageCount'] as num?)?.toInt() ?? 0;

    List<BrickSetInstruction> instructions = const [];
    List<String> images = const [];
    final futures = <Future>[];

    if (instructionsCount > 0) {
      futures.add(
        _fetchInstructions(variant).then((v) => instructions = v),
      );
    }
    if (additionalImgCount > 0 && setId != null) {
      futures.add(
        _fetchAdditionalImages(setId).then((v) => images = v),
      );
    }
    if (futures.isNotEmpty) await Future.wait(futures);

    return BrickSetExtras(
      rating: (rating != null && rating > 0 && ratingCount > 0) ? rating : null,
      ratingCount: ratingCount,
      reviewCount: reviewCount,
      bricksetUrl: bricksetUrl,
      instructions: instructions,
      additionalImages: images,
    );
  }

  Future<List<BrickSetInstruction>> _fetchInstructions(String setNumber) async {
    final url = Uri.parse(
      'https://brickset.com/api/v3.asmx/getInstructions2'
      '?apiKey=${Uri.encodeComponent(K.bsKey)}'
      '&setNumber=${Uri.encodeComponent(setNumber)}',
    );
    try {
      final r = await _client.get(url).timeout(const Duration(seconds: 14));
      if (r.statusCode != 200) return const [];
      final body = r.body;
      final ji   = body.indexOf('{');
      if (ji < 0) return const [];
      final d = jsonDecode(body.substring(ji)) as Map<String, dynamic>;
      if (d['status'] != 'success') return const [];
      final list = d['instructions'] as List? ?? const [];
      return list
          .map((e) {
            final m = e as Map;
            final u = (m['URL'] ?? m['url']) as String?;
            if (u == null || u.isEmpty) return null;
            return BrickSetInstruction(
              url: u,
              description: (m['description'] as String?) ?? '',
            );
          })
          .whereType<BrickSetInstruction>()
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<String>> _fetchAdditionalImages(dynamic setId) async {
    final url = Uri.parse(
      'https://brickset.com/api/v3.asmx/getAdditionalImages'
      '?apiKey=${Uri.encodeComponent(K.bsKey)}'
      '&setID=$setId',
    );
    try {
      final r = await _client.get(url).timeout(const Duration(seconds: 14));
      if (r.statusCode != 200) return const [];
      final body = r.body;
      final ji   = body.indexOf('{');
      if (ji < 0) return const [];
      final d = jsonDecode(body.substring(ji)) as Map<String, dynamic>;
      if (d['status'] != 'success') return const [];
      final list = d['additionalImages'] as List? ?? const [];
      return list
          .map((e) {
            final m = e as Map;
            return (m['imageURL'] ?? m['thumbnailURL']) as String?;
          })
          .whereType<String>()
          .where((u) => u.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  // ── eBay via Cloudflare Worker + D1 cache ─────────────────────────────────
  // The Worker holds the RapidAPI key server-side.
  // All users share one cached result per set/condition per 7 days.
  // Worker endpoint: POST /ebay  { num, condition, name? }
  // Response: { source, avg, median, min, max, count, fetched_at, age_hours }

  /// The shared prices of [nums], which also puts them on the server's
  /// nightly list. No device id is sent. Null when it couldn't be reached.
  Future<Map<String, ({double avg, DateTime date})>?> fetchWanted(
      List<String> nums) async {
    try {
      final r = await _client.post(
        Uri.parse('${K.workerUrl}wanted'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'sets': nums}),
      ).timeout(const Duration(seconds: 15));
      if (r.statusCode != 200) return null;
      final prices = (jsonDecode(r.body) as Map)['prices'] as Map;
      return {
        for (final e in prices.entries)
          e.key as String: (
            avg: (e.value['avg'] as num).toDouble(),
            date: DateTime.fromMillisecondsSinceEpoch(
                e.value['fetched_at'] as int),
          ),
      };
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> fetchEbay(
    String num,
    String name, {
    required bool sealed,
    // Skips the Worker's shared 7-day D1 cache, guaranteeing a live
    // RapidAPI call (see handleEbay in cloudflare-worker/worker.js for why
    // this exists -- the cache silently ate almost every call otherwise,
    // even ones from the client's own "force" refresh). Not exposed on the
    // public refresh path -- see CollectionProvider.refreshEbay, which
    // only sets this true for dev-mode "Force refresh all" specifically,
    // to avoid a regular user's tap suddenly costing real RapidAPI calls
    // that used to be free cache hits shared across everyone.
    bool force = false,
  }) async {
    final condition = sealed ? 'sealed' : 'open';
    final endpoint  = Uri.parse('${K.workerUrl}ebay');

    try {
      final r = await _client.post(
        endpoint,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'num':       num,
          'condition': condition,
          'name':      name,
          if (force) 'force': true,
        }),
      ).timeout(const Duration(seconds: 20));

      // Worker forwards eBay error codes as-is
      if (r.statusCode == 403) throw ApiException('not_subscribed');
      if (r.statusCode == 429) throw ApiException('rate_limited');
      if (r.statusCode != 200) throw ApiException('http_${r.statusCode}');

      final d = jsonDecode(r.body) as Map<String, dynamic>;

      return {
        'avg':        (d['avg']    as dynamic?)?.toDouble(),
        'median':     (d['median'] as dynamic?)?.toDouble(),
        'min':        (d['min']    as dynamic?)?.toDouble(),
        'max':        (d['max']    as dynamic?)?.toDouble(),
        'count':      d['count']   as int? ?? 0,
        // Pass through cache metadata for debugging
        'source':     d['source']  as String? ?? 'live',
        'age_hours':  d['age_hours'] as int? ?? 0,
      };
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException('network_error');
    }
  }

  /// A real, currently-active eBay listing for a set, via the Worker's
  /// GET /ebay/product (the official eBay Browse API, not the RapidAPI
  /// sold-price one above) -- returns null whenever nothing's found,
  /// including the common "EBAY_CLIENT_ID/SECRET not configured yet" case
  /// (see cloudflare-worker/worker.js's handleEbayProduct), so callers
  /// should always have a plain search-link fallback ready, not treat
  /// null as an error state worth surfacing.
  Future<String?> fetchEbayProductUrl(String num, String name) async {
    try {
      final r = await _client.get(
        Uri.parse('${K.workerUrl}ebay/product'
            '?set=${Uri.encodeComponent(num)}&name=${Uri.encodeComponent(name)}'),
      ).timeout(const Duration(seconds: 10));
      if (r.statusCode != 200) return null;
      final d = jsonDecode(r.body) as Map<String, dynamic>;
      if (d['found'] != true) return null;
      return d['url'] as String?;
    } catch (_) {
      return null;
    }
  }
}

class ApiException implements Exception {
  final String code;
  const ApiException(this.code);
  @override String toString() => 'ApiException($code)';
}

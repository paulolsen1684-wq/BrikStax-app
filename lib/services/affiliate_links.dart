// lib/services/affiliate_links.dart
//
// Amazon/eBay/Target SEARCH links for a LEGO set. There's no specific
// product URL for an arbitrary set -- Rebrickable doesn't give us an ASIN
// or eBay listing id -- so unlike the Worker's buildAmazonAffiliateLink/
// buildEbayAffiliateLink (which tag one human-curated deal URL), these
// build a search results page instead. eBay's carries our campaign id
// (K.ebayCampaignId, a public identifier, not a key).
import '../utils/ebay_affiliate.dart';
import 'constants.dart';

/// No partner code: Amazon declined the application in September 2026, and its
/// app policy doesn't allow price tracking.
String amazonSearchUrl(String setNum, String name) {
  final q = Uri.encodeQueryComponent('LEGO $setNum $name'.trim());
  return 'https://www.amazon.com/s?k=$q';
}

String ebaySearchUrl(String setNum, String name) {
  final q = Uri.encodeQueryComponent('LEGO $setNum $name'.trim());
  return 'https://www.ebay.com/sch/i.html?_nkw=$q'
      '&mkevt=1&mkcid=1&mkrid=$kEbayUsRotationId&toolid=10001&customid=wishlist'
      '&campid=${K.ebayCampaignId}';
}

/// Target's own search. Earns nothing until BrikStax joins its partner program.
String targetSearchUrl(String setNum, String name) {
  final q = Uri.encodeQueryComponent('LEGO $setNum $name'.trim());
  return 'https://www.target.com/s?searchTerm=$q';
}

// The rating pop-up and the links on shared cards (January 11, 2027 update).
import 'package:brikstax/models/lego_set.dart';
import 'package:brikstax/services/constants.dart';
import 'package:brikstax/services/review_service.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime(2027, 1, 20);

List<LegoSet> _sets(int n, {double paid = 50, double worth = 80, int days = 5}) =>
    [for (var i = 0; i < n; i++) LegoSet(id: '$i', num: '1000$i', name: 'Set',
        status: 'sealed', paid: paid, ebaySealed: worth,
        addedAt: _now.subtract(Duration(days: i == 0 ? days : 0)))];

void main() {
  test('asks for a rating only when there is good news', () {
    bool ask(List<LegoSet> s, [DateTime? last]) =>
        ReviewService.shouldAsk(s, last, _now);
    expect(ask(_sets(5)), isTrue);
    expect(ask(_sets(4)), isFalse, reason: 'too few sets');
    expect(ask([]), isFalse);
    expect(ask(_sets(5, worth: 40)), isFalse, reason: 'collection is down');
    expect(ask(_sets(5, days: 2)), isFalse, reason: 'too new');
    expect(ask(_sets(5), _now.subtract(const Duration(days: 60))), isFalse);
    expect(ask(_sets(5), _now.subtract(const Duration(days: 121))), isTrue);
  });

  test('shared set links are web addresses', () {
    expect(setPageUrl('75355'), 'https://brikstax.pages.dev/set?n=75355');
  });
}

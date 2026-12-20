// News summaries arrive as HTML from some feeds, cut off mid-tag.
import 'package:brikstax/services/news.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String? clean(String? s) =>
      NewsItem.fromJson({'id': 1, 'title': 't', 'summary': s}).summary;

  test('summaries are plain text', () {
    expect(clean("<img src='a.png'/><p>Antoni Gaud&iacute;. <a href=\"https"),
        'Antoni Gaudi.');
    expect(clean('Tom &amp; Jerry&#39;s  <b>set</b>'), "Tom & Jerry's set");
    expect(clean('Nothing to change'), 'Nothing to change');
    expect(clean(null), isNull);
  });
}

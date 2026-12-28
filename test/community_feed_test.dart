// A post approved while the app is open must show on the next visit to the
// Community tab, which stays mounted behind the other tabs.
import 'dart:convert';
import 'package:brikstax/screens/community_feed_screen.dart';
import 'package:brikstax/services/device_identity.dart';
import 'package:brikstax/services/feature_flag_service.dart';
import 'package:brikstax/services/theme_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('the feed reloads on every visit to the tab', (tester) async {
    SharedPreferences.setMockInitialValues({'device_identity_id': 'me'});
    final feeds = <Uri>[];
    final posts = <Map<String, Object?>>[];
    final client = MockClient((req) async {
      final body = switch (req.url.path) {
        '/features' => {'community_feed': true},
        '/community/claim-rewards' => {'briksEarned': 0},
        _ => {'posts': posts},
      };
      if (req.url.path == '/community/feed') feeds.add(req.url);
      return http.Response(jsonEncode(body), 200);
    });

    await http.runWithClient(() async {
      await DeviceIdentity.instance.init();
      await FeatureFlagService.instance.init();
      Widget app({required bool open}) => MaterialApp(
          theme: ThemeService.instance.activeTheme,
          home: TickerMode(
              enabled: open, child: const CommunityFeedScreen()));

      await tester.pumpWidget(app(open: true));
      await tester.pump(const Duration(seconds: 1));
      expect(feeds, hasLength(1));
      expect(find.text('new mount for the wall.'), findsNothing);

      posts.add({
        'id': 40, 'userId': 'me', 'imageUrl': 'https://example.com/a.jpg',
        'caption': 'new mount for the wall.', 'setNum': '10283',
        'submittedAt': DateTime.now().millisecondsSinceEpoch,
        'likeCount': 0, 'likedByMe': false,
      });
      await tester.pumpWidget(app(open: false));
      await tester.pump(const Duration(seconds: 1));
      expect(feeds, hasLength(1));

      await tester.pumpWidget(app(open: true));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(feeds, hasLength(2));
      expect(feeds.last.queryParameters['user_id'], 'me');
      expect(find.text('#10283'), findsOneWidget);
    }, () => client);
    tester.takeException(); // the example photo can't load in a test
  });
}

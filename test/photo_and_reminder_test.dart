// Community photos must reach the server without location data, and a user who
// declines notifications must be able to carry on (Sentry FLUTTER-1Q, -1R).
import 'dart:io';
import 'package:brikstax/services/local_notification_service.dart';
import 'package:brikstax/utils/image_letterbox.dart';
import 'package:brikstax/utils/image_privacy.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  group('photos', () {
    late Directory dir;
    late File photo;
    setUp(() async {
      dir = await Directory.systemTemp.createTemp('brikstax_test');
      messenger.setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => dir.path);
      final src = img.Image(width: 300, height: 600);
      img.fill(src, color: img.ColorRgb8(200, 30, 30));
      src.exif.imageIfd['Make'] = 'Tester';
      src.exif.gpsIfd['GPSLatitudeRef'] = 'N';
      photo = await File('${dir.path}/in.jpg').writeAsBytes(img.encodeJpg(src));
      expect(img.decodeJpg(await photo.readAsBytes())!.exif.isEmpty, isFalse);
    });
    tearDown(() => dir.delete(recursive: true));

    test('padding keeps the whole photo and drops its metadata', () async {
      final out = await ImageLetterbox.pad(photo);
      final got = img.decodeJpg(await out!.readAsBytes())!;
      expect((got.width, got.height), (480, 600));
      expect(got.getPixel(2, 300).r, lessThan(40)); // the bar
      expect(got.getPixel(240, 300).r, greaterThan(160)); // the photo
      expect(got.exif.isEmpty, isTrue);
    });

    test('stripping drops the metadata', () async {
      final out = await ImagePrivacy.stripMetadata(photo);
      expect(img.decodeJpg(await out!.readAsBytes())!.exif.isEmpty, isTrue);
    });
  });

  test('declining notifications leaves the reminder off, without an error',
      () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    IOSFlutterLocalNotificationsPlugin.registerWith();
    SharedPreferences.setMockInitialValues({});
    var allow = false;
    final calls = <String>[];
    messenger.setMockMethodCallHandler(
        const MethodChannel('dexterous.com/flutter/local_notifications'),
        (call) async {
      calls.add(call.method);
      switch (call.method) {
        case 'requestPermissions': return allow;
        case 'checkPermissions': return {'isEnabled': allow};
        case 'zonedSchedule':
          if (!allow) throw PlatformException(code: 'Error 2003');
      }
      return true;
    });
    try {
      final svc = LocalNotificationService.instance;
      final now = DateTime.now();
      // Today's reminder is due at the last minute of the day.
      SharedPreferences.setMockInitialValues({
        'daily_reminder_roll_day': '${now.year}-'
            '${now.month.toString().padLeft(2, "0")}-'
            '${now.day.toString().padLeft(2, "0")}',
        'daily_reminder_roll_show': true,
        'daily_reminder_roll_minute': 24 * 60 - 1,
      });
      await svc.setOptedIn(true);
      expect(svc.optedIn, isFalse);
      expect(calls, isNot(contains('zonedSchedule')));

      allow = true;
      await svc.setOptedIn(true);
      expect(svc.optedIn, isTrue);
      expect(calls, contains('zonedSchedule'));

      // Turned off later in the phone's own settings.
      allow = false;
      calls.clear();
      await svc.syncDailyFiveReminder();
      expect(calls, isNot(contains('zonedSchedule')));
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}

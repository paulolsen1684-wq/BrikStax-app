// 2.5.0 moves everyone to Market once; whatever they pick afterwards sticks.
import 'package:brikstax/services/theme_service.dart';
import 'package:brikstax/theme/app_themes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  test('an update starts on Market, then keeps the choice', () async {
    SharedPreferences.setMockInitialValues({'brik_theme': 'starwars'});
    final svc = ThemeService.instance;
    await svc.init();
    expect(svc.currentTheme, BrikTheme.slate);
    await svc.setTheme(BrikTheme.city);
    await svc.init();
    expect(svc.currentTheme, BrikTheme.city);
  });

  test('text on every theme is readable', () {
    double contrast(a, b) {
      final x = a.computeLuminance() + .05, y = b.computeLuminance() + .05;
      return x > y ? x / y : y / x;
    }
    for (final t in BrikTheme.values) {
      final c = BrikColors.forTheme(t);
      for (final (name, fg, bg, min) in [
        ('text', c.tx, c.cardBg, 7.0), ('muted', c.tx2, c.cardBg, 4.5),
        ('muted on page', c.tx2, c.surface, 4.5),
        ('accent', c.primary, c.cardBg, 4.5),
        ('button', c.onPrimary, c.primary, 4.5),
        ('gain', c.positive, c.cardBg, 4.5),
        ('loss', c.negative, c.cardBg, 4.5),
      ]) {
        expect(contrast(fg, bg), greaterThanOrEqualTo(min),
            reason: '${t.name}: $name');
      }
    }
  });
}

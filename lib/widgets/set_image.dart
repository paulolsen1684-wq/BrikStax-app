// lib/widgets/set_image.dart — set photo that floats on a dark well.
//
// Rebrickable's set images are a mix of transparent PNGs and plain JPEGs on
// white; on the dark Concept 2 cards the JPEGs show as glaring white boxes.
// This knocks out white that is connected to the image's edge (so white
// bricks inside the model are kept), on-device and at thumbnail size. Images
// that already have transparency, or a non-white backdrop, pass through.
import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../theme/app_themes.dart';

class SetImage extends StatefulWidget {
  final String? url;
  const SetImage(this.url, {super.key});
  @override State<SetImage> createState() => _SetImageState();
}

class _SetImageState extends State<SetImage> {
  ui.Image? _image;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(SetImage old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url) {
      _image = null;
      _failed = false;
      _load();
    }
  }

  Future<void> _load() async {
    final url = widget.url;
    if (url == null || url.isEmpty) {
      _failed = true;
      return;
    }
    final ready = _Cutouts.ready(url);
    if (ready != null) {
      _image = ready;
      return;
    }
    try {
      final img = await _Cutouts.load(url);
      if (mounted && widget.url == url) setState(() => _image = img);
    } catch (_) {
      if (mounted && widget.url == url) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return Center(child: Icon(Icons.view_in_ar_outlined,
          color: context.bt.tx2, size: 28));
    }
    if (_image == null) return const SizedBox.shrink();
    return RawImage(image: _image, fit: BoxFit.contain,
        filterQuality: FilterQuality.medium);
  }
}

/// A set photo at share-card size, for painting directly. Not cached (about
/// 2MB each): the caller owns it and must [dispose] it.
class SetArt {
  final ui.Image image;
  /// The part that isn't transparent, so the model can sit on a surface.
  final Rect bounds;
  /// True when the backdrop is transparent, false for a full rectangle.
  final bool cutOut;
  SetArt._(this.image, this.bounds, this.cutOut);

  void dispose() => image.dispose();

  static Future<SetArt> load(String url) async {
    final img = await _Cutouts._cut(await _Cutouts._decode(url, 720));
    final w = img.width, h = img.height;
    final full = Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble());
    final data = await img.toByteData();
    if (data == null) return SetArt._(img, full, false);
    final px = data.buffer.asUint8List();
    var l = w, t = h, r = -1, b = -1, clear = 0;
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        if (px[(y * w + x) * 4 + 3] < 16) {
          clear++;
          continue;
        }
        if (x < l) l = x;
        if (x > r) r = x;
        if (y < t) t = y;
        if (y > b) b = y;
      }
    }
    if (r < 0 || clear < w * h * .05) return SetArt._(img, full, false);
    return SetArt._(img, Rect.fromLTRB(l.toDouble(), t.toDouble(),
        r + 1.0, b + 1.0), true);
  }
}

/// One large set photo with its white backdrop removed (the set page).
class SetArtView extends StatefulWidget {
  final String url;
  const SetArtView(this.url, {super.key});
  @override State<SetArtView> createState() => _SetArtViewState();
}

class _SetArtViewState extends State<SetArtView> {
  SetArt? _art;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final art = await SetArt.load(widget.url);
      if (mounted) {
        setState(() => _art = art);
      } else {
        art.dispose();
      }
    } catch (_) {} // the page works without the picture
  }

  @override
  void dispose() {
    _art?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RawImage(image: _art?.image,
      fit: BoxFit.contain, filterQuality: FilterQuality.medium);
}

class _Cutouts {
  static const _px = 240;   // decode box; wells are ~68dp
  static const _max = 150;  // ~230KB each
  static const _white = 244; // min channel value that counts as backdrop

  static final _done = <String, ui.Image>{};
  static final _pending = <String, Future<ui.Image>>{};

  static ui.Image? ready(String url) => _done[url];

  static Future<ui.Image> load(String url) =>
      _pending[url] ??= _make(url).then((img) {
        if (_done.length >= _max) _done.remove(_done.keys.first);
        return _done[url] = img;
      // Block body on purpose: returning the removed future would make
      // whenComplete wait on itself forever.
      }).whenComplete(() { _pending.remove(url); });

  static Future<ui.Image> _make(String url) async {
    return _cut(await _decode(url));
  }

  static Future<ui.Image> _cut(ui.Image src) async {
    final data = await src.toByteData(); // premultiplied RGBA
    if (data == null) return src;
    final px = data.buffer.asUint8List();
    if (!_knockOut(px, src.width, src.height)) return src;
    final out = Completer<ui.Image>();
    ui.decodeImageFromPixels(px, src.width, src.height,
        ui.PixelFormat.rgba8888, out.complete);
    final img = await out.future;
    src.dispose();
    return img;
  }

  static Future<ui.Image> _decode(String url, [int box = _px]) {
    final c = Completer<ui.Image>();
    final stream = ResizeImage(CachedNetworkImageProvider(url),
            width: box, height: box, policy: ResizeImagePolicy.fit)
        .resolve(ImageConfiguration.empty);
    late final ImageStreamListener l;
    l = ImageStreamListener((info, _) {
      if (!c.isCompleted) c.complete(info.image.clone());
      info.dispose();
      stream.removeListener(l);
    }, onError: (e, st) {
      if (!c.isCompleted) c.completeError(e, st);
      stream.removeListener(l);
    });
    stream.addListener(l);
    return c.future;
  }

  /// Clears edge-connected white in place. False = nothing to clear.
  static bool _knockOut(Uint8List p, int w, int h) {
    int low(int i) {
      final o = i * 4;
      final m = p[o] < p[o + 1] ? p[o] : p[o + 1];
      return m < p[o + 2] ? m : p[o + 2];
    }
    bool backdrop(int i) => p[i * 4 + 3] == 255 && low(i) >= _white;

    final seen = Uint8List(w * h);
    final stack = <int>[];
    void visit(int i) {
      if (seen[i] == 0 && backdrop(i)) {
        seen[i] = 1;
        stack.add(i);
      }
    }
    for (var x = 0; x < w; x++) { visit(x); visit((h - 1) * w + x); }
    for (var y = 0; y < h; y++) { visit(y * w); visit(y * w + w - 1); }
    if (stack.isEmpty) return false;

    while (stack.isNotEmpty) {
      final i = stack.removeLast(), x = i % w;
      if (x > 0) visit(i - 1);
      if (x < w - 1) visit(i + 1);
      if (i >= w) visit(i - w);
      if (i < w * (h - 1)) visit(i + w);
    }

    for (var i = 0; i < seen.length; i++) {
      final o = i * 4, x = i % w;
      if (seen[i] == 1) {
        p[o] = p[o + 1] = p[o + 2] = p[o + 3] = 0;
        continue;
      }
      // Anti-aliased rim: un-blend the white so edges don't glow.
      final rim = (x > 0 && seen[i - 1] == 1) ||
          (x < w - 1 && seen[i + 1] == 1) ||
          (i >= w && seen[i - w] == 1) ||
          (i < w * (h - 1) && seen[i + w] == 1);
      if (!rim || p[o + 3] != 255) continue;
      final a = ((255 - low(i)) * 2).clamp(0, 255);
      for (var c = 0; c < 3; c++) {
        p[o + c] = (p[o + c] - (255 - a)).clamp(0, a);
      }
      p[o + 3] = a;
    }
    return true;
  }
}

// Hands a file to the phone's share sheet.
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

/// iPads refuse to open the share sheet without a place to point it at.
Rect shareOrigin(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  return Rect.fromCenter(center: size.center(Offset.zero), width: 1, height: 1);
}

/// Shares [bytes] as a file called [name], and says so if that fails.
Future<void> shareFile(BuildContext context, Uint8List bytes,
        {required String name, required String mimeType, String? text}) =>
    shareOrExplain(context, ShareParams(
      files: [XFile.fromData(bytes, mimeType: mimeType, name: name)],
      // Phones ignore the XFile name and would send a random one.
      fileNameOverrides: [name],
      text: text,
      sharePositionOrigin: shareOrigin(context),
    ));

Future<void> shareOrExplain(BuildContext context, ShareParams params) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await SharePlus.instance.share(params);
  } catch (_) {
    messenger.showSnackBar(const SnackBar(
        content: Text('Couldn\'t open the share sheet. Try again.')));
  }
}

// lib/widgets/share/photo_backdrop.dart — picking and cropping the photo a
// share card can sit on, and the two image shapes.
//
// The crop is freeform on purpose: a locked 9:16 can't show more than the
// photo has, so it forced people to cut things out. Cards show the whole photo
// over a blurred copy of itself instead (SharePhoto in set_cards.dart). The
// picker asks camera or gallery first because the system picker's own camera
// button isn't reliable on every Android skin.
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/whats_new_service.dart';
import '../../theme/app_themes.dart';
import '../../theme/tokens.dart';
import '../whats_new_banner.dart';

/// Story is 9:16, Post is 4:5 (Instagram's tallest feed shape).
enum ShareFormat {
  story(640),
  post(450);

  final double height; // on a 360-wide canvas
  const ShareFormat(this.height);
}

/// Null if the player backs out of either step.
Future<File?> pickBackdropPhoto(BuildContext context) async {
  final bt = context.bt;
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    builder: (ctx) => SafeArea(child: Padding(
      padding: const EdgeInsets.symmetric(vertical: BrikSpace.sm),
      child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        for (final (icon, label, value) in const [
          (Icons.photo_camera_outlined, 'Take a photo', ImageSource.camera),
          (Icons.photo_library_outlined, 'Choose from gallery',
              ImageSource.gallery),
        ])
          ListTile(
            leading: Icon(icon, color: bt.primary),
            title: Text(label, style: BrikType.ui(size: 16, color: bt.tx)),
            onTap: () => Navigator.pop(ctx, value),
          ),
      ])),
    )),
  );
  if (source == null) return null;
  final picked = await ImagePicker()
      .pickImage(source: source, maxWidth: 1600, imageQuality: 90);
  if (picked == null) return null;

  // Freeform -- no aspectRatio passed, lockAspectRatio:false on both
  // platforms -- so the user can crop to whatever shape actually fits what
  // they want in frame; PhotoBackdropCard letterboxes the result onto the
  // fixed-ratio canvas instead of forcing it to match. Colors still match
  // BrikStax's ink/yellow brand pair; Android additionally already has
  // BrikStaxCropTheme wired up natively (AndroidManifest.xml/styles.xml).
  //
  // A persistent 3x3 rule-of-thirds grid (showCropGrid, added 2026-08-19
  // per user request for "focus" guidance on the crop screen itself) sits
  // permanently over the crop box, not just while dragging -- since this
  // is a real native screen (Android's UCropActivity / iOS's
  // TOCropViewController), not a Flutter widget, there's no way to
  // overlay custom Flutter UI on it; this grid option is the actual
  // native crop tool's own composition-guide feature, just switched on
  // and styled to match. iOS's native cropper already shows its own
  // built-in grid while dragging as standard platform behavior -- nothing
  // to configure there.
  final cropped = await ImageCropper().cropImage(
    sourcePath: picked.path,
    compressQuality: 90,
    uiSettings: [
      AndroidUiSettings(
        toolbarTitle: 'Crop Photo',
        toolbarColor: bt.surface,
        toolbarWidgetColor: bt.primary,
        activeControlsWidgetColor: bt.primary,
        statusBarLight: !bt.isDark,
        lockAspectRatio: false,
        showCropGrid: true,
        cropGridRowCount: 3,
        cropGridColumnCount: 3,
        cropGridColor: bt.primary.withValues(alpha: .7),
        cropGridStrokeWidth: 1,
        cropFrameColor: bt.primary,
      ),
      IOSUiSettings(
        title: 'Crop Photo',
        aspectRatioLockEnabled: false,
        resetAspectRatioEnabled: true,
        aspectRatioPickerButtonHidden: true,
      ),
    ],
  );
  if (cropped == null) return null; // user backed out of the crop step

  // "Crop & frame your own photo" quest task -- see whats_new_service.dart.
  // One shared call site here covers all three share screens, unlike the
  // open/format tasks which need their own hook per screen.
  final result = await WhatsNewService.instance.completeTask('crop_own_photo');
  if (context.mounted) showWhatsNewFeedback(context, result);

  return File(cropped.path);
}

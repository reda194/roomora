import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/option_card.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/secondary_button.dart';

/// Where a scanned photo comes from.
enum ScanSource { camera, library }

/// Returns the picked photo's file path, or `null` if the user backed out.
/// Swappable so tests don't need the platform plugin.
typedef PhotoPicker = Future<String?> Function(ScanSource source);

/// The bottom bar's Scan button (not in Figma beyond the button itself):
/// snap or choose a photo of furniture and AI Roomora finds similar pieces.
abstract final class Scan {
  static PhotoPicker picker = _imagePicker;

  static Future<String?> _imagePicker(ScanSource source) async {
    final file = await ImagePicker().pickImage(
      source: source == ScanSource.camera
          ? ImageSource.camera
          : ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 85,
    );
    return file?.path;
  }

  /// Asks camera or library, picks a photo, then opens AI Roomora with it.
  static Future<void> start(BuildContext context) async {
    final source = await showAppSheet<ScanSource>(
      context: context,
      barrierLabel: 'Close scan',
      blurSigma: 2,
      builder: (sheetContext) => OptionSheetBody(
        title: 'Scan furniture',
        children: [
          Text(
            'Snap or choose a photo of a piece you like — AI Roomora will '
            'find similar furniture.',
            style: AppTextStyles.bodySecondary,
          ),
          SizedBox(height: 32.h),
          PrimaryButton(
            label: 'Take Photo',
            onPressed: () => Navigator.of(sheetContext).pop(ScanSource.camera),
          ),
          SizedBox(height: 16.h),
          SecondaryButton(
            label: 'Choose from Library',
            onPressed: () => Navigator.of(sheetContext).pop(ScanSource.library),
          ),
        ],
      ),
    );
    if (source == null || !context.mounted) return;

    String? path;
    try {
      path = await picker(source);
    } on Exception {
      path = null;
      if (context.mounted && source == ScanSource.camera) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              "The camera isn't available. Choose a photo from your "
              'library instead.',
            ),
          ),
        );
      }
    }
    if (path == null || !context.mounted) return;
    context.push(AppRoutes.aiChat, extra: AiChatArgs(photoPath: path));
  }
}

/// Route `extra` for AI Roomora's chat.
class AiChatArgs {
  const AiChatArgs({this.photoPath});

  /// A scanned photo to search with straight away.
  final String? photoPath;
}

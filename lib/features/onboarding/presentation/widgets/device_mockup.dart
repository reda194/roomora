import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/constants/app_assets.dart';

/// Figma: "Device 14PM" — phone frame with a screenshot and Dynamic Island.
///
/// Child insets are the Figma percentages of the device box, so the mockup
/// stays proportional at any [width].
class DeviceMockup extends StatelessWidget {
  const DeviceMockup({
    super.key,
    required this.screenImage,
    required this.width,
  });

  final String screenImage;
  final double width;

  /// Figma box: 270.415 x 555.
  static const double aspectRatio = 270.415 / 555;

  @override
  Widget build(BuildContext context) {
    final height = width / aspectRatio;

    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        children: [
          // iPhone14pro2: inset 0, object-cover.
          Positioned.fill(
            child: Image.asset(AppAssets.deviceFrame, fit: BoxFit.cover),
          ),
          // image: inset 1.84% / 4.5% / 1.84% / 4.32% (top/right/bottom/left).
          Positioned(
            top: height * 0.0184,
            right: width * 0.045,
            bottom: height * 0.0184,
            left: width * 0.0432,
            child: Image.asset(screenImage, fit: BoxFit.fill),
          ),
          // Island: inset 3.26% / 36.67% / 92.83% / 36.67%.
          Positioned(
            top: height * 0.0326,
            right: width * 0.3667,
            bottom: height * 0.9283,
            left: width * 0.3667,
            child: SvgPicture.asset(AppAssets.deviceIsland, fit: BoxFit.fill),
          ),
        ],
      ),
    );
  }
}

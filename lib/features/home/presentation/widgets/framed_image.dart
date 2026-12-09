import 'package:flutter/widgets.dart';

/// Places [asset] at [frame] — fractions (left, top, width, height) of the
/// parent box — reproducing Figma's per-image art direction. Overflow is
/// allowed; clip in the parent if the design clips.
class FramedImage extends StatelessWidget {
  const FramedImage({super.key, required this.asset, required this.frame});

  final String asset;
  final Rect frame;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) => Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: frame.left * box.maxWidth,
            top: frame.top * box.maxHeight,
            width: frame.width * box.maxWidth,
            height: frame.height * box.maxHeight,
            child: Image.asset(asset, fit: BoxFit.fill),
          ),
        ],
      ),
    );
  }
}

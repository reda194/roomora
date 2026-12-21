import 'package:flutter/material.dart';

/// Places [asset] at [frame] — fractions (left, top, width, height) of the
/// parent box — reproducing Figma's per-image art direction. Overflow is
/// allowed; clip in the parent if the design clips.
///
/// [asset] may also be an https URL (live catalog photos); those have no
/// art direction, so they are fitted with [BoxFit.contain], not stretched.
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
            child: ProductPhoto(
              asset,
              fit: ProductPhoto.isNetwork(asset) ? BoxFit.contain : BoxFit.fill,
            ),
          ),
        ],
      ),
    );
  }
}

/// A product photo from the app bundle (demo) or the CDN (live), with a
/// neutral placeholder while loading or if the image is missing/broken.
class ProductPhoto extends StatelessWidget {
  const ProductPhoto(this.source, {super.key, this.fit = BoxFit.contain});

  final String source;
  final BoxFit fit;

  static bool isNetwork(String source) =>
      source.startsWith('https://') || source.startsWith('http://');

  @override
  Widget build(BuildContext context) {
    if (source.isEmpty) return const _PhotoPlaceholder();
    if (!isNetwork(source)) return Image.asset(source, fit: fit);
    return Image.network(
      source,
      fit: fit,
      loadingBuilder: (context, child, progress) =>
          progress == null ? child : const _PhotoPlaceholder(loading: true),
      errorBuilder: (context, error, stack) => const _PhotoPlaceholder(),
    );
  }
}

class _PhotoPlaceholder extends StatelessWidget {
  const _PhotoPlaceholder({this.loading = false});

  final bool loading;

  @override
  Widget build(BuildContext context) => Center(
    child: loading
        ? const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Icon(
            Icons.chair_outlined,
            color: Theme.of(context).disabledColor,
            semanticLabel: 'Image unavailable',
          ),
  );
}

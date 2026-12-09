import 'package:flutter/widgets.dart';

/// Reserves at least [minHeight] — a Figma top-to-top distance — so the next
/// widget lands at its Figma position regardless of font-metric rounding,
/// while still growing if the content is taller (e.g. accessibility sizes).
class TopAlignedBox extends StatelessWidget {
  const TopAlignedBox({
    super.key,
    required this.minHeight,
    required this.child,
    this.alignment = Alignment.topLeft,
  });

  final double minHeight;
  final Widget child;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Align(alignment: alignment, child: child),
    );
  }
}

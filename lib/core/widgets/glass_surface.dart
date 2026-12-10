import 'package:flutter/widgets.dart';
import 'package:liquid_glass_easy/liquid_glass_easy.dart';

/// The app's one liquid-glass material: a rounded lens that refracts,
/// lightly frosts and tints whatever is painted behind it.
///
/// Every glass surface — app bars, the Home header, the bottom nav bar,
/// the Scan button, pills — uses [style], so they all read as the same
/// glass. On Impeller (iOS, Android API 29+) it bends the live backdrop;
/// on Skia it falls back to frost + tint + a lit rim.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.cornerRadius,
    required this.child,
    this.color,
  });

  /// Corner radius of the lens; half the height makes a capsule.
  final double cornerRadius;

  /// Tint override (defaults to [style]'s thin white).
  final Color? color;

  final Widget child;

  /// Clear glass: a thin white tint and light blur keep content visible
  /// through it, a wide, strong edge band bends that content, and a slight
  /// zoom plus a thin colour fringe make it read as a real lens.
  static const LiquidGlassStyle style = LiquidGlassStyle(
    specular: LiquidGlassLight.specular(),
    color: Color(0x1AFFFFFF),
    blur: 1.5,
    refractionIndex: 1.35,
    refractionWidth: 22,
    magnification: 1.08,
    dispersion: 1.5,
  );

  @override
  Widget build(BuildContext context) {
    return LiquidGlassLens(
      style: style.copyWith(
        shape: LiquidGlassShape.roundedRectangle(cornerRadius: cornerRadius),
        color: color,
      ),
      child: child,
    );
  }
}

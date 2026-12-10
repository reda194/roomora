import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:liquid_glass_easy/liquid_glass_easy.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'app_back_button.dart';
import 'glass_surface.dart';

/// Floating liquid-glass app bar: a capsule that refracts and frosts the
/// content scrolling underneath it.
///
/// Holds the usual header row — back button, centered title, trailing
/// [actions] — inside a [LiquidGlassAppBar]. Don't put it in a layout
/// directly: wrap the screen body in [GlassAppBarOverlay], which floats the
/// bar over the body, and leave a [GlassAppBar.slot] where the old header
/// row sat so the content below keeps its Figma position.
///
/// On Impeller (iOS, Android API 29+) the glass refracts the live backdrop.
/// On Skia it falls back to a frosted look.
class GlassAppBar extends StatelessWidget {
  const GlassAppBar({
    super.key,
    this.title,
    this.titleWidget,
    this.onBack,
    this.showBack = true,
    this.actions = const [],
  }) : assert(title != null || titleWidget != null);

  /// Plain title, drawn in [AppTextStyles.appBarTitle].
  final String? title;

  /// Custom title (e.g. title + subtitle). Wins over [title].
  final Widget? titleWidget;

  /// Back button tap. Null pops the current route.
  final VoidCallback? onBack;

  final bool showBack;

  /// Trailing widgets, usually 48px circular icon buttons.
  final List<Widget> actions;

  /// Gap between the capsule rim and the 48px buttons. The capsule grows
  /// by this much past the original 48px header row on every side, so the
  /// buttons sit exactly where Figma puts them.
  static double get inset => 6.w;

  /// Height of the original header row; the buttons inside the capsule.
  static double get rowHeight => 48.w;

  /// Placeholder for the header row inside a scrolling column, so content
  /// below it keeps its Figma position while scrolling under the bar.
  static Widget get slot => SizedBox(height: rowHeight);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => LiquidGlassAppBar(
        width: constraints.maxWidth,
        height: rowHeight + inset * 2,
        horizontalPadding: inset,
        actionSpacing: 8.w,
        style: GlassSurface.style,
        foregroundColor: AppColors.primary,
        leading: showBack ? AppBackButton(onPressed: onBack) : null,
        title: titleWidget ?? Text(title!, style: AppTextStyles.appBarTitle),
        actions: actions,
      ),
    );
  }
}

/// Floats [appBar] over [child] at the spot the Figma header row occupies:
/// [top] below the safe area, [horizontal] in from the screen edges. The
/// bar is expected to grow past that row by [GlassAppBar.inset] per side
/// (a [GlassAppBar], or the Home header).
///
/// [child] should leave a matching slot (e.g. [GlassAppBar.slot]) at that
/// spot and must not clip its top, so it scrolls under the glass.
class GlassAppBarOverlay extends StatelessWidget {
  const GlassAppBarOverlay({
    super.key,
    required this.appBar,
    required this.child,
    this.top,
    this.horizontal,
  });

  final Widget appBar;
  final Widget child;

  /// Header row's distance below the safe area. Defaults to 16.h.
  final double? top;

  /// Header row's distance from the screen edges. Defaults to 24.w.
  final double? horizontal;

  @override
  Widget build(BuildContext context) {
    final inset = GlassAppBar.inset;
    final side = (horizontal ?? 24.w) - inset;
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        Positioned(
          left: side,
          right: side,
          top: MediaQuery.paddingOf(context).top + (top ?? 16.h) - inset,
          child: appBar,
        ),
      ],
    );
  }
}

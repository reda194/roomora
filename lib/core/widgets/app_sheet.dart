import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Shows a bottom sheet over a dimmed, blurred backdrop — the Figma "Bg"
/// overlay (black @24% + background blur) used by the Filter and Payment
/// Method sheets. The sheet slides up, can be dragged down to dismiss, and
/// never grows taller than the screen below the status bar.
///
/// Resolves to whatever the sheet pops with, or `null` if dismissed.
Future<T?> showAppSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  double blurSigma = 10,
  String barrierLabel = 'Close',
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: barrierLabel,
    barrierColor: Colors.transparent, // scrim + blur drawn below
    transitionDuration: const Duration(milliseconds: 300),
    pageBuilder: (context, animation, _) => _SheetOverlay(
      animation: animation,
      blurSigma: blurSigma,
      builder: builder,
    ),
  );
}

class _SheetOverlay extends StatelessWidget {
  const _SheetOverlay({
    required this.animation,
    required this.blurSigma,
    required this.builder,
  });

  final Animation<double> animation;
  final double blurSigma;
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: AnimatedBuilder(
              animation: curved,
              builder: (context, _) => BackdropFilter(
                filter: ImageFilter.blur(
                  sigmaX: blurSigma * curved.value,
                  sigmaY: blurSigma * curved.value,
                ),
                child: ColoredBox(
                  color: AppColors.scrim.withValues(
                    alpha: AppColors.scrim.a * curved.value,
                  ),
                ),
              ),
            ),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).animate(curved),
            // Never taller than the screen below the status bar; the sheet
            // scrolls if its content doesn't fit (landscape, large text).
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight:
                    MediaQuery.sizeOf(context).height -
                    MediaQuery.paddingOf(context).top -
                    24,
              ),
              child: _DragToDismiss(child: Builder(builder: builder)),
            ),
          ),
        ),
      ],
    );
  }
}

/// Follows a downward drag; dismisses on a flick or past a third of the
/// sheet's height, otherwise springs back.
class _DragToDismiss extends StatefulWidget {
  const _DragToDismiss({required this.child});

  final Widget child;

  @override
  State<_DragToDismiss> createState() => _DragToDismissState();
}

class _DragToDismissState extends State<_DragToDismiss> {
  double _dy = 0;
  bool _dragging = false;

  void _onUpdate(DragUpdateDetails d) => setState(() {
    _dragging = true;
    _dy = (_dy + d.delta.dy).clamp(0, double.infinity);
  });

  void _onEnd(DragEndDetails d) {
    final height = context.size?.height ?? 1;
    final velocity = d.primaryVelocity ?? 0;
    if (velocity > 700 || _dy > height / 3) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _dragging = false;
      _dy = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onVerticalDragUpdate: _onUpdate,
      onVerticalDragEnd: _onEnd,
      child: AnimatedContainer(
        duration: _dragging ? Duration.zero : const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, _dy, 0),
        child: widget.child,
      ),
    );
  }
}

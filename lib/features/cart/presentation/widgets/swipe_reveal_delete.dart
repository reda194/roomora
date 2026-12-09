import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/constants/app_assets.dart';

/// Figma: Cart swipe state (1:8118) — dragging an item right slides it
/// 58px (x 24 → 82) to reveal a red 38px trash button at the left edge.
///
/// Drag right past half-way (or fling right) to open, left to close; tap
/// the trash to delete; tap the card while open to close it. Screen-reader
/// users get a "Remove" custom action instead of the gesture.
class SwipeRevealDelete extends StatefulWidget {
  const SwipeRevealDelete({
    super.key,
    required this.child,
    required this.onDelete,
    required this.deleteLabel,
  });

  final Widget child;
  final VoidCallback onDelete;

  /// Accessible label, e.g. "Remove Ox eyes chair".
  final String deleteLabel;

  /// Figma reveal distance (82 − 24).
  static double get revealExtent => 58.w;

  @override
  State<SwipeRevealDelete> createState() => _SwipeRevealDeleteState();
}

class _SwipeRevealDeleteState extends State<SwipeRevealDelete> {
  double _dx = 0;
  bool _dragging = false;

  double get _extent => SwipeRevealDelete.revealExtent;
  bool get _isOpen => _dx > 0;

  void _onDragUpdate(DragUpdateDetails d) => setState(() {
    _dragging = true;
    // A little rubber-band past the reveal point.
    _dx = (_dx + d.delta.dx).clamp(0, _extent * 1.3);
  });

  void _onDragEnd(DragEndDetails d) {
    final velocity = d.primaryVelocity ?? 0;
    final open = velocity > 300 || (velocity > -300 && _dx > _extent / 2);
    setState(() {
      _dragging = false;
      _dx = open ? _extent : 0;
    });
  }

  void _close() => setState(() => _dx = 0);

  @override
  Widget build(BuildContext context) {
    final progress = (_dx / _extent).clamp(0.0, 1.0);
    return Semantics(
      customSemanticsActions: {
        CustomSemanticsAction(label: widget.deleteLabel): widget.onDelete,
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Trash button (38px, red Iconly "Delete"), centred vertically.
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            child: Center(
              child: Opacity(
                opacity: progress,
                child: IgnorePointer(
                  ignoring: !_isOpen,
                  child: Semantics(
                    button: true,
                    label: widget.deleteLabel,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: widget.onDelete,
                      child: SizedBox.square(
                        dimension: 38.w,
                        child: Center(
                          child: SvgPicture.asset(
                            AppAssets.delete,
                            width: 28.5.w,
                            height: 31.6667.w,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          GestureDetector(
            onHorizontalDragUpdate: _onDragUpdate,
            onHorizontalDragEnd: _onDragEnd,
            child: AnimatedContainer(
              duration: _dragging
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              transform: Matrix4.translationValues(_dx, 0, 0),
              child: Stack(
                children: [
                  widget.child,
                  // While open, a tap on the card closes it instead.
                  if (_isOpen && !_dragging)
                    Positioned.fill(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _close,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

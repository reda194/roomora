import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency.dart';

/// Figma: price "Container" (1:8460) — 2px track (black@10%) across the
/// full width, black active segment, 26px white thumbs with a 2px black
/// ring, and the value centered 6px below each thumb.
///
/// Built on [RangeSlider] (drag, keyboard and screen-reader support) with
/// custom shapes. Thumbs travel inset by [_thumbInset] so the default
/// $100–$500 lands on the Figma thumb positions.
class PriceRangeSlider extends StatelessWidget {
  const PriceRangeSlider({
    super.key,
    required this.values,
    required this.min,
    required this.max,
    required this.onChanged,
    this.step = 10,
    this.currency = 'USD',
  });

  /// Labels use this currency's prefix ($ for USD, `SAR ` for SAR).
  final String currency;

  final RangeValues values;
  final double min;
  final double max;
  final double step;
  final ValueChanged<RangeValues> onChanged;

  static const double _designWidth = 380;
  static const double _thumbInset = 36.25;

  static String format(double v, [String currency = 'USD']) =>
      '${currencyPrefix(currency)}${v.round()}';

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        final inset = width * _thumbInset / _designWidth;
        double xOf(double v) =>
            inset + (v - min) / (max - min) * (width - 2 * inset);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 28.w,
              child: SliderTheme(
                data: SliderThemeData(
                  trackHeight: 2,
                  rangeTrackShape: _FullWidthTrackShape(inset: inset),
                  rangeThumbShape: _RingThumbShape(radius: 13.w),
                  overlayShape: SliderComponentShape.noOverlay,
                  rangeTickMarkShape: const RoundRangeSliderTickMarkShape(
                    tickMarkRadius: 0,
                  ),
                  showValueIndicator: ShowValueIndicator.never,
                ),
                child: RangeSlider(
                  values: values,
                  min: min,
                  max: max,
                  divisions: ((max - min) / step).round(),
                  labels: RangeLabels(
                    format(values.start, currency),
                    format(values.end, currency),
                  ),
                  onChanged: onChanged,
                ),
              ),
            ),
            SizedBox(height: 6.w),
            // Value labels centered under their thumbs.
            SizedBox(
              height: 19.2.w,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final v in [values.start, values.end])
                    Positioned(
                      left: xOf(v) - 40.w,
                      width: 80.w,
                      child: ExcludeSemantics(
                        child: Text(
                          format(v, currency),
                          textAlign: TextAlign.center,
                          style: AppTextStyles.valueLabel,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Thumbs travel within [inset] of each end; the inactive line spans the
/// full width, the active line joins the two thumb centers.
class _FullWidthTrackShape extends RangeSliderTrackShape {
  const _FullWidthTrackShape({required this.inset});

  final double inset;

  @override
  Rect getPreferredRect({
    required RenderBox parentBox,
    Offset offset = Offset.zero,
    required SliderThemeData sliderTheme,
    bool isEnabled = false,
    bool isDiscrete = false,
  }) {
    final height = sliderTheme.trackHeight ?? 2;
    final size = parentBox.size;
    return Rect.fromLTWH(
      offset.dx + inset,
      offset.dy + (size.height - height) / 2,
      size.width - 2 * inset,
      height,
    );
  }

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required Offset startThumbCenter,
    required Offset endThumbCenter,
    bool isEnabled = false,
    bool isDiscrete = false,
    required TextDirection textDirection,
  }) {
    final height = sliderTheme.trackHeight ?? 2;
    final y = startThumbCenter.dy - height / 2;
    final canvas = context.canvas;
    canvas.drawRect(
      Rect.fromLTWH(offset.dx, y, parentBox.size.width, height),
      Paint()..color = AppColors.border,
    );
    canvas.drawRect(
      Rect.fromLTRB(startThumbCenter.dx, y, endThumbCenter.dx, y + height),
      Paint()..color = AppColors.primary,
    );
  }
}

/// White disc with a 2px black ring (Figma Ellipse 293/294, r 13).
class _RingThumbShape extends RangeSliderThumbShape {
  const _RingThumbShape({required this.radius});

  final double radius;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      Size.fromRadius(radius + 1);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    bool isDiscrete = false,
    bool isEnabled = false,
    bool isOnTop = false,
    TextDirection textDirection = TextDirection.ltr,
    required SliderThemeData sliderTheme,
    Thumb thumb = Thumb.start,
    bool isPressed = false,
  }) {
    final canvas = context.canvas;
    canvas.drawCircle(center, radius, Paint()..color = AppColors.card);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }
}

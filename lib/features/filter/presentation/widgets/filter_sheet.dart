import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/primary_button.dart';
import '../models/filter_criteria.dart';
import 'price_range_slider.dart';

/// Shows the Filter sheet over a blurred, dimmed backdrop.
/// Resolves to the applied criteria, or `null` if dismissed.
Future<FilterCriteria?> showFilterSheet(
  BuildContext context, {
  FilterCriteria initial = const FilterCriteria(),
  PriceDomain domain = PriceDomain.figma,
}) {
  // Figma "Bg" (1:8443): black@24% over a background blur (CSS blur 10px).
  return showAppSheet<FilterCriteria>(
    context: context,
    barrierLabel: 'Close filter',
    blurSigma: 10,
    builder: (_) => FilterSheet(initial: initial, domain: domain),
  );
}

/// Figma: Filter (1:8298) sheet — white, top radius 24, 24px side insets.
/// Vertical gaps are Figma distances from the sheet top (y 389).
class FilterSheet extends StatefulWidget {
  const FilterSheet({
    super.key,
    this.initial = const FilterCriteria(),
    this.domain = PriceDomain.figma,
  });

  final FilterCriteria initial;
  final PriceDomain domain;

  @override
  State<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<FilterSheet> {
  late FilterCriteria _criteria = widget.initial;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        child: Padding(
          // Clear All ends 46 above the bottom = home indicator 34 + 12.
          padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, bottomInset + 12.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _header(),
              SizedBox(height: 16.h), // header 405–453 → "Price Range" 469
              Text('Price Range', style: AppTextStyles.sectionLabel),
              SizedBox(height: 16.h), // label 469–493 → chart 509
              Center(
                child: SvgPicture.asset(
                  AppAssets.priceHistogram,
                  width: 210.w,
                  height: 56.w,
                  excludeFromSemantics: true,
                ),
              ),
              SizedBox(height: 12.h), // chart → track 577
              PriceRangeSlider(
                values: _criteria.price,
                min: widget.domain.min,
                max: widget.domain.max,
                step: widget.domain.step,
                currency: widget.domain.currency,
                onChanged: (v) =>
                    setState(() => _criteria = _criteria.copyWith(price: v)),
              ),
              SizedBox(height: 16.h), // labels end 630 → "Category" 646
              Text('Category', style: AppTextStyles.sectionLabel),
              SizedBox(height: 16.h), // label 646–670 → tags 686
              Wrap(
                spacing: 12.w,
                runSpacing: 12.h,
                children: [
                  for (final c in FilterCriteria.availableCategories)
                    _Tag(
                      label: c,
                      selected: _criteria.categories.contains(c),
                      onTap: () => setState(
                        () => _criteria = _criteria.toggleCategory(c),
                      ),
                    ),
                ],
              ),
              SizedBox(height: 16.h), // tags end 768 → button 784
              PrimaryButton(
                label: 'Apply Filter',
                onPressed: () => Navigator.of(context).pop(_criteria),
              ),
              SizedBox(height: 16.h), // button end 840 → "Clear All" 856
              Center(
                child: Semantics(
                  button: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(
                      () => _criteria = widget.domain == PriceDomain.figma
                          ? FilterCriteria.cleared
                          : FilterCriteria.allOf(widget.domain),
                    ),
                    child: Text(
                      'Clear All',
                      style: AppTextStyles.destructiveAction,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Close button (48, #F1F1F1) left; "Filter" centered on the same row.
  Widget _header() {
    return SizedBox(
      height: 48.w,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Semantics(
              button: true,
              label: 'Close',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  width: 48.w,
                  height: 48.w,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.surfaceMuted,
                    shape: BoxShape.circle,
                  ),
                  child: SvgPicture.asset(
                    AppAssets.close,
                    width: 24.w,
                    height: 24.w,
                  ),
                ),
              ),
            ),
          ),
          Text('Filter', style: AppTextStyles.appBarTitle),
        ],
      ),
    );
  }
}

/// Figma "List" tag — 16x8 padding (incl. 1px border), radius 24. Unselected: #F1F1F1 with a
/// black@2% hairline; selected: white with a 1px black border.
class _Tag extends StatelessWidget {
  const _Tag({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          // Figma strokes sit inside the box; Flutter borders add to padding,
          // so 15/7 + 1px border = Figma's 16/8.
          padding: EdgeInsets.symmetric(horizontal: 15.w, vertical: 7.h),
          decoration: BoxDecoration(
            color: selected ? AppColors.card : AppColors.surfaceMuted,
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.borderSubtle,
            ),
            borderRadius: BorderRadius.circular(24.r),
          ),
          child: Text(label, style: AppTextStyles.tag),
        ),
      ),
    );
  }
}

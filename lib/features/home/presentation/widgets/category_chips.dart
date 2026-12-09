import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../models/home_models.dart';

/// Figma: category row (1:7599) — 67px circles, 4px apart, scrolling
/// horizontally with 24px side insets. Selected = white with #ECE8E5 ring;
/// others = white@40%. Icons are 32px.
class CategoryChips extends StatelessWidget {
  const CategoryChips({
    super.key,
    required this.categories,
    required this.selected,
    required this.onSelected,
  });

  final List<Category> categories;
  final CategoryKind selected;
  final ValueChanged<Category> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 67.w,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 24.w),
        itemCount: categories.length,
        separatorBuilder: (_, __) => SizedBox(width: 4.w),
        itemBuilder: (context, i) {
          final category = categories[i];
          return _Chip(
            category: category,
            isSelected: category.kind == selected,
            onTap: () => onSelected(category),
          );
        },
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.category,
    required this.isSelected,
    required this.onTap,
  });

  final Category category;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final size = 67.w;
    final icon = category.icon;
    return Semantics(
      button: true,
      selected: isSelected,
      label: category.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox.square(
          dimension: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SvgPicture.asset(
                isSelected
                    ? AppAssets.circleWhite
                    : AppAssets.circleTranslucent,
                width: size,
                height: size,
              ),
              if (icon != null)
                SvgPicture.asset(icon, width: 32.w, height: 32.w)
              else
                ExcludeSemantics(
                  child: Text(category.label, style: AppTextStyles.chipLabel),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

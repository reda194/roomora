import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../../core/widgets/app_search_field.dart';
import '../../../../core/widgets/top_aligned_box.dart';
import '../models/faq_item.dart';

/// Figma: Help & support (1:10055) — frame 428x926.
///
/// Search field (y 135) filtering an FAQ accordion from y 209. Rows are 24
/// tall (question Regular 14 / 1.55 + 24px chevron); collapsed rows are 56
/// apart with 2%-black dividers; an expanded row shows its answer (Regular
/// 16 / 1.8, 40%) 40 below the question and the next row 140 below that.
/// One answer is open at a time.
class HelpSupportScreen extends StatefulWidget {
  const HelpSupportScreen({
    super.key,
    this.items = FaqItem.placeholders,
    this.initiallyExpanded,
  });

  final List<FaqItem> items;

  /// Index of the answer open on entry (Figma shows the 3rd open).
  final int? initiallyExpanded;

  @override
  State<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends State<HelpSupportScreen> {
  final _query = TextEditingController();
  late int? _expanded = widget.initiallyExpanded;

  @override
  void initState() {
    super.initState();
    _query.addListener(() => setState(() => _expanded = null));
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.profile);
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = [
      for (var i = 0; i < widget.items.length; i++)
        if (widget.items[i].matches(_query.text)) i,
    ];
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(
              24.w,
              16.h,
              24.w,
              MediaQuery.paddingOf(context).bottom + 24.h,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 48.w,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: AppBackButton(onPressed: _back),
                      ),
                      Text('Help & support', style: AppTextStyles.appBarTitle),
                    ],
                  ),
                ),
                SizedBox(height: 24.h), // header end 111 → search 135
                // Figma placeholder reads "Search language" (copy slip).
                AppSearchField(controller: _query, hintText: 'Search help'),
                SizedBox(height: 24.h), // search end 185 → first row 209
                if (visible.isEmpty)
                  Padding(
                    padding: EdgeInsets.only(top: 24.h),
                    child: Text(
                      'No results for “${_query.text.trim()}”',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodySecondary,
                    ),
                  ),
                for (var k = 0; k < visible.length; k++)
                  _FaqEntry(
                    item: widget.items[visible[k]],
                    expanded: _expanded == visible[k],
                    isLast: k == visible.length - 1,
                    onToggle: () => setState(() {
                      _expanded = _expanded == visible[k] ? null : visible[k];
                    }),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FaqEntry extends StatelessWidget {
  const _FaqEntry({
    required this.item,
    required this.expanded,
    required this.isLast,
    required this.onToggle,
  });

  final FaqItem item;
  final bool expanded;
  final bool isLast;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          expanded: expanded,
          label: item.question,
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onToggle,
            child: SizedBox(
              height: 24.w,
              child: Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(top: 1.h),
                      child: Text(
                        item.question,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.listItem,
                      ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  SvgPicture.asset(
                    expanded
                        ? AppAssets.chevronUpAlt
                        : AppAssets.chevronDownAlt,
                    width: 24.w,
                    height: 24.w,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (expanded) ...[
          SizedBox(height: 16.h), // question 321 → answer 361
          TopAlignedBox(
            minHeight: isLast ? 0 : 140.h, // answer 361 → next row 501
            child: Text(item.answer, style: AppTextStyles.faqAnswer),
          ),
        ] else if (!isLast) ...[
          SizedBox(height: 16.h),
          SvgPicture.asset(
            AppAssets.dividerSubtle,
            width: double.infinity,
            height: 1,
            fit: BoxFit.fill,
          ),
          SizedBox(height: 15.h),
        ],
      ],
    );
  }
}

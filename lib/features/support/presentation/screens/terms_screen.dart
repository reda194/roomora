import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../../core/widgets/top_aligned_box.dart';
import '../models/legal_section.dart';

/// Figma: Terms & Conditions (1:10191) — frame 428x926.
///
/// Fixed header; the document scrolls beneath it with an always-visible
/// 6px black thumb (radius 28) whose right edge sits at x 404. Headings
/// (Regular 16 / 20) are 36 above their first paragraph; paragraphs
/// (Regular 14 / 1.8, 352 wide) start 181 apart, and the next heading
/// starts 174 below the previous section's last paragraph.
class TermsScreen extends StatefulWidget {
  const TermsScreen({super.key, this.sections = LegalSection.placeholderTerms});

  final List<LegalSection> sections;

  @override
  State<TermsScreen> createState() => _TermsScreenState();
}

class _TermsScreenState extends State<TermsScreen> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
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
    final sections = widget.sections;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, 0),
                child: SizedBox(
                  height: 48.w,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: AppBackButton(onPressed: _back),
                      ),
                      Text(
                        'Terms & Conditions',
                        style: AppTextStyles.appBarTitle,
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: RawScrollbar(
                  controller: _scroll,
                  thumbVisibility: true,
                  thumbColor: AppColors.primary,
                  thickness: 6.w,
                  radius: Radius.circular(28.r),
                  crossAxisMargin: 24.w, // thumb right edge at x 404
                  mainAxisMargin: 8.h,
                  child: SingleChildScrollView(
                    controller: _scroll,
                    // Text column is 352 wide; the right 28 hold the thumb.
                    padding: EdgeInsets.fromLTRB(
                      24.w,
                      23.h, // header end 111 → "Terms" 134
                      52.w,
                      MediaQuery.paddingOf(context).bottom + 24.h,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var s = 0; s < sections.length; s++) ...[
                          TopAlignedBox(
                            minHeight: 36.h, // heading → first paragraph
                            child: Text(
                              sections[s].title,
                              style: AppTextStyles.groupCaption,
                            ),
                          ),
                          for (
                            var p = 0;
                            p < sections[s].paragraphs.length;
                            p++
                          )
                            TopAlignedBox(
                              minHeight: p < sections[s].paragraphs.length - 1
                                  ? 181
                                        .h // paragraph → next paragraph
                                  : (s < sections.length - 1 ? 174.h : 0),
                              child: Text(
                                sections[s].paragraphs[p],
                                style: AppTextStyles.legalBody,
                              ),
                            ),
                        ],
                      ],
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
}

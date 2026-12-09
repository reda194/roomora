import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../../core/widgets/top_aligned_box.dart';
import '../cubit/language_cubit.dart';

/// Figma: Language (1:9905) — frame 428x926.
///
/// "Suggested Languages" (y 135) and "Other Languages" (y 347) captions,
/// language rows 56 apart (24 tall + 16, divider, + 15) with 2%-black
/// dividers; the selected language shows a 24px check at the right.
class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    void back() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.profile);
      }
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          bottom: false,
          child: BlocBuilder<LanguageCubit, String>(
            builder: (context, selected) {
              final cubit = context.read<LanguageCubit>();
              return SingleChildScrollView(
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
                            child: AppBackButton(onPressed: back),
                          ),
                          Text('Language', style: AppTextStyles.appBarTitle),
                        ],
                      ),
                    ),
                    SizedBox(height: 24.h), // header end 111 → caption 135
                    _Section(
                      title: 'Suggested Languages',
                      languages: AppLanguage.suggested,
                      selected: selected,
                      onSelect: cubit.select,
                      // Figma draws a divider after the last suggestion too.
                      trailingDivider: true,
                    ),
                    SizedBox(height: 23.h), // divider 323 → caption 347
                    _Section(
                      title: 'Other Languages',
                      languages: AppLanguage.others,
                      selected: selected,
                      onSelect: cubit.select,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.languages,
    required this.selected,
    required this.onSelect,
    this.trailingDivider = false,
  });

  final String title;
  final List<AppLanguage> languages;
  final String selected;
  final ValueChanged<String> onSelect;
  final bool trailingDivider;

  @override
  Widget build(BuildContext context) {
    final divider = SvgPicture.asset(
      AppAssets.dividerSubtle,
      width: double.infinity,
      height: 1,
      fit: BoxFit.fill,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TopAlignedBox(
          minHeight: 36.h, // caption → first row
          child: Text(title, style: AppTextStyles.listCaption),
        ),
        for (var i = 0; i < languages.length; i++) ...[
          if (i > 0) ...[divider, SizedBox(height: 15.h)],
          _LanguageRow(
            language: languages[i],
            isSelected: languages[i].code == selected,
            onTap: () => onSelect(languages[i].code),
          ),
          if (i < languages.length - 1 || trailingDivider)
            SizedBox(height: 16.h),
        ],
        if (trailingDivider) divider,
      ],
    );
  }
}

class _LanguageRow extends StatelessWidget {
  const _LanguageRow({
    required this.language,
    required this.isSelected,
    required this.onTap,
  });

  final AppLanguage language;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: language.name,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: 24.h,
          child: Row(
            children: [
              Expanded(
                child: Text(language.name, style: AppTextStyles.sectionLabel),
              ),
              if (isSelected)
                SvgPicture.asset(AppAssets.check, width: 24.w, height: 24.w),
            ],
          ),
        ),
      ),
    );
  }
}

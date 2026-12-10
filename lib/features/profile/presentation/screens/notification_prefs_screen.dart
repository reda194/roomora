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
import '../../../../core/widgets/glass_app_bar.dart';
import '../../../../core/widgets/toggle_row.dart';
import '../cubit/notification_prefs_cubit.dart';

/// Notification Preferences — not in Figma; the Security tab's switch list
/// (1:9967): one [ToggleRow] per topic with its description underneath,
/// separated by the subtle divider. Opened from Profile.
class NotificationPrefsScreen extends StatelessWidget {
  const NotificationPrefsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<NotificationPrefsCubit>();
    const topics = NotificationTopic.values;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: GlassAppBarOverlay(
          appBar: GlassAppBar(
            title: 'Notifications',
            onBack: () => context.canPop()
                ? context.pop()
                : context.go(AppRoutes.profile),
          ),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              24.w,
              MediaQuery.paddingOf(context).top + 16.h,
              24.w,
              24.h,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GlassAppBar.slot,
                SizedBox(height: 24.h),
                for (var i = 0; i < topics.length; i++) ...[
                  if (i > 0) ...[
                    SizedBox(height: 16.h),
                    SvgPicture.asset(
                      AppAssets.dividerSubtle,
                      width: double.infinity,
                      height: 1,
                      fit: BoxFit.fill,
                    ),
                    SizedBox(height: 15.h),
                  ],
                  ToggleRow(
                    label: topics[i].label,
                    value: prefs.isOn(topics[i]),
                    onChanged: (on) => prefs.set(topics[i], on),
                  ),
                  SizedBox(height: 4.h),
                  Text(topics[i].description, style: AppTextStyles.caption),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

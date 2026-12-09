import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../../core/widgets/app_search_field.dart';
import '../../../../core/widgets/top_aligned_box.dart';
import '../models/app_notification.dart';

/// Figma: Notification (1:10111) — frame 428x926.
///
/// Search field (y 135), then groups ("Today" 201, "Yesterday" 335) of
/// white cards (radius 12, 12 padding) 16 apart: a 40px black icon circle,
/// title (Medium 14 / 1.4) with the date (Regular 12) at the right, and a
/// two-line message (Regular 12 / 1.55, 40%, 257 wide).
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({
    super.key,
    this.notifications = AppNotification.placeholders,
  });

  final List<AppNotification> notifications;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _query = TextEditingController();

  @override
  void initState() {
    super.initState();
    _query.addListener(() => setState(() {}));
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
      context.go(AppRoutes.home);
    }
  }

  /// Groups in first-seen order, keeping only matching notifications.
  List<(String, List<AppNotification>)> get _groups {
    final groups = <String, List<AppNotification>>{};
    for (final n in widget.notifications) {
      if (n.matches(_query.text)) groups.putIfAbsent(n.group, () => []).add(n);
    }
    return [for (final e in groups.entries) (e.key, e.value)];
  }

  @override
  Widget build(BuildContext context) {
    final groups = _groups;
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
                      Text('Notification', style: AppTextStyles.appBarTitle),
                    ],
                  ),
                ),
                SizedBox(height: 24.h), // header end 111 → search 135
                // Figma placeholder reads "Search language" (copy slip).
                AppSearchField(
                  controller: _query,
                  hintText: 'Search notifications',
                ),
                if (groups.isEmpty)
                  Padding(
                    padding: EdgeInsets.only(top: 40.h),
                    child: Text(
                      _query.text.trim().isEmpty
                          ? 'No notifications yet'
                          : 'No results for “${_query.text.trim()}”',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodySecondary,
                    ),
                  ),
                for (final (title, items) in groups) ...[
                  SizedBox(height: 16.h), // search/card end → caption
                  TopAlignedBox(
                    minHeight: 36.h, // caption → first card
                    child: Text(title, style: AppTextStyles.groupCaption),
                  ),
                  for (var i = 0; i < items.length; i++) ...[
                    if (i > 0) SizedBox(height: 16.h),
                    _NotificationCard(notification: items[i]),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.notification});

  final AppNotification notification;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label:
          '${notification.title}, ${notification.dateLabel}. '
          '${notification.message}',
      excludeSemantics: true,
      child: Container(
        padding: EdgeInsets.all(12.w),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40.w,
              height: 40.w,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
              child: SvgPicture.asset(
                notification.icon,
                width: 18.w,
                height: 18.w,
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 20.h,
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.notificationTitle,
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Text(
                          notification.dateLabel,
                          style: AppTextStyles.notificationDate,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 4.h),
                  // Figma gives the message a 34px box although two lines
                  // at 12 / 1.55 need 37.2 — the second line spills ~3px
                  // into the card's bottom padding. Reserve 34 for layout
                  // (card stays 82 tall) and let the text paint fully.
                  SizedBox(
                    width: 257.w,
                    height: 34.h,
                    child: OverflowBox(
                      alignment: Alignment.topLeft,
                      maxHeight: double.infinity,
                      child: Text(
                        notification.message,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.notificationBody,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

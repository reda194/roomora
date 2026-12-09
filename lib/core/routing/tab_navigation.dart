import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../widgets/app_bottom_nav_bar.dart';
import 'app_routes.dart';

/// Shared bottom-bar behaviour: Home resets to Home; the other tabs open
/// their screen on top (Figma: Bag = order history). Tapping the current
/// tab does nothing.
void openTab(BuildContext context, AppTab tab, {required AppTab current}) {
  if (tab == current) return;
  switch (tab) {
    case AppTab.home:
      context.go(AppRoutes.home);
    case AppTab.bag:
      context.push(AppRoutes.orderHistory);
    case AppTab.favorites:
      context.push(AppRoutes.favorites);
    case AppTab.profile:
      context.push(AppRoutes.profile);
  }
}

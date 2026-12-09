import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_text_styles.dart';

/// "Don't have an account? Sign Up" / "Already have an account? Sign In",
/// centred under the auth forms.
class AuthSwitchLink extends StatelessWidget {
  const AuthSwitchLink({
    super.key,
    required this.question,
    required this.action,
    required this.onTap,
  });

  final String question;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Semantics(
        button: true,
        label: '$question $action',
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 8.h),
            child: Text.rich(
              TextSpan(
                text: '$question ',
                style: AppTextStyles.bodySecondary,
                children: [TextSpan(text: action, style: AppTextStyles.link)],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

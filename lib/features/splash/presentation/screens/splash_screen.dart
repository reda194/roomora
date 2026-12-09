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
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../cubit/splash_cubit.dart';

/// Figma: 01_Onboarding (node 1:11053), frame 428x926.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<SplashCubit, SplashState>(
      listener: (context, state) {
        if (state is SplashCompleted) {
          // A restored session skips onboarding and sign-in.
          final signedIn = context.read<AuthCubit>().state.isSignedIn;
          context.go(signedIn ? AppRoutes.home : AppRoutes.onboarding);
        }
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: AppColors.background,
          body: Center(
            // Logo and Title Container: 204 wide, centered on both axes.
            child: SizedBox(
              width: 204.w,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SvgPicture.asset(
                    AppAssets.logo,
                    width: 134.156.w,
                    height: 135.w,
                    semanticsLabel: 'Roomora logo',
                  ),
                  SizedBox(height: 40.h),
                  Text(
                    'Roomora'.toUpperCase(),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    style: AppTextStyles.brandTitle,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

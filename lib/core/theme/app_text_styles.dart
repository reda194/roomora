import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'app_colors.dart';

/// Text styles taken from Figma.
///
/// Figma line height (px) is converted to Flutter's multiplier:
/// `height = lineHeightPx / fontSizePx`.
abstract final class AppTextStyles {
  static const String fontFamily = 'Poppins';

  /// Poppins Medium 40 / 51, tracking -0.8, uppercase (splash brand title).
  static TextStyle get brandTitle => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w500,
    fontSize: 40.sp,
    height: 51 / 40,
    letterSpacing: -0.8.sp,
    color: AppColors.primary,
  );

  /// Poppins SemiBold 34 / 51 (onboarding headline).
  static TextStyle get headlineLarge => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w600,
    fontSize: 34.sp,
    height: 51 / 34,
    color: AppColors.primary,
  );

  /// Poppins Regular 16 / 25 (body copy, text links).
  static TextStyle get bodyLarge => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 16.sp,
    height: 25 / 16,
    color: AppColors.primary,
  );

  /// Poppins Medium 22 / 1.3 (form screen title).
  static TextStyle get titleLarge => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w500,
    fontSize: 22.sp,
    height: 1.3,
    color: AppColors.heading,
  );

  /// Poppins Regular 14 / 1.8, secondary color (screen subtitle).
  static TextStyle get subtitle => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 14.sp,
    height: 1.8,
    color: AppColors.textSecondary,
  );

  /// Poppins Medium 16 / 1.4 (form field label).
  static TextStyle get fieldLabel => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w500,
    fontSize: 16.sp,
    height: 1.4,
    color: AppColors.primary,
  );

  /// Poppins Regular 14 / 1.4 (input text; hint uses [inputHint]).
  static TextStyle get input => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 14.sp,
    height: 1.4,
    color: AppColors.primary,
  );

  static TextStyle get inputHint =>
      input.copyWith(color: AppColors.textSecondary);

  /// Poppins SemiBold 14 / 1.099, tracking 0.07 ("Or continue with").
  static TextStyle get dividerLabel => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w600,
    fontSize: 14.sp,
    height: 1.099,
    letterSpacing: 0.07.sp,
    color: AppColors.textSecondary,
  );

  /// Poppins Regular 16 / 1.3 (outlined/social button label).
  static TextStyle get buttonSecondary => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 16.sp,
    height: 1.3,
    color: AppColors.primary,
  );

  /// Poppins Medium 20 / 26, tracking 0.1 (centered header title).
  static TextStyle get appBarTitle => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w500,
    fontSize: 20.sp,
    height: 26 / 20,
    letterSpacing: 0.1.sp,
    color: AppColors.primary,
  );

  /// Poppins SemiBold 26 / 1.2 (section headline, e.g. "Verification Code").
  static TextStyle get headlineMedium => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w600,
    fontSize: 26.sp,
    height: 1.2,
    color: AppColors.primary,
  );

  /// Poppins Regular 16 / 1.4, secondary color (supporting copy).
  static TextStyle get bodySecondary => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 16.sp,
    height: 1.4,
    color: AppColors.textSecondary,
  );

  /// Poppins Medium 16 / 1.4, black (inline action, e.g. "Resend").
  static TextStyle get link => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w500,
    fontSize: 16.sp,
    height: 1.4,
    color: AppColors.primary,
  );

  /// Poppins Regular 24 / 1.3 (one-time-code digit).
  static TextStyle get otpDigit => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 24.sp,
    height: 1.3,
    color: AppColors.primary,
  );

  /// Poppins Medium 34 / 1.2 (home headline).
  static TextStyle get displayMedium => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w500,
    fontSize: 34.sp,
    height: 1.2,
    color: AppColors.primary,
  );

  /// Poppins Medium 22 / 1.2 (text category chip, e.g. "All").
  static TextStyle get chipLabel => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w500,
    fontSize: 22.sp,
    height: 1.2,
    color: AppColors.primary,
  );

  /// Poppins Regular 16 / 24 (product name).
  static TextStyle get productName => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 16.sp,
    height: 24 / 16,
    color: AppColors.primary,
  );

  /// Poppins SemiBold 18, normal line height (price, section title).
  static TextStyle get price => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w600,
    fontSize: 18.sp,
    color: AppColors.primary,
  );

  static TextStyle get sectionTitle => price;

  /// Poppins Regular 16, normal line height ("See All").
  static TextStyle get textAction => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 16.sp,
    color: AppColors.primary,
  );

  /// Poppins Medium 16 / 24, tracking 0.08 (form/sheet section label).
  static TextStyle get sectionLabel => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w500,
    fontSize: 16.sp,
    height: 24 / 16,
    letterSpacing: 0.08.sp,
    color: AppColors.primary,
  );

  /// Poppins Regular 16 / 1.2, tracking 0.08 (filter tag).
  static TextStyle get tag => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 16.sp,
    height: 1.2,
    letterSpacing: 0.08.sp,
    color: AppColors.primary,
  );

  /// Poppins Medium 16 / 1.2 (slider value label, e.g. "$100").
  static TextStyle get valueLabel => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w500,
    fontSize: 16.sp,
    height: 1.2,
    color: AppColors.primary,
  );

  /// Poppins Regular 16 / 24, tracking 0.08, error color ("Clear All").
  static TextStyle get destructiveAction => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 16.sp,
    height: 24 / 16,
    letterSpacing: 0.08.sp,
    color: AppColors.error,
  );

  /// Poppins Regular 16 / 25 (search input; hint uses [searchHint]).
  static TextStyle get searchInput => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 16.sp,
    height: 25 / 16,
    color: AppColors.primary,
  );

  static TextStyle get searchHint =>
      searchInput.copyWith(color: AppColors.textSecondary);

  /// Poppins Medium 16 / 1.55 (list section header, e.g. "Recent Search").
  static TextStyle get listHeader => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w500,
    fontSize: 16.sp,
    height: 1.55,
    color: AppColors.primary,
  );

  /// Poppins Regular 14 / 1.55 (list row text).
  static TextStyle get listItem => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 14.sp,
    height: 1.55,
    color: AppColors.primary,
  );

  /// Poppins Regular 12 / 1.55 (small inline action, e.g. "Remove all").
  static TextStyle get captionAction => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 12.sp,
    height: 1.55,
    color: AppColors.primary,
  );

  /// Poppins Regular 16 / 1.55 (list footer link).
  static TextStyle get listLink => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 16.sp,
    height: 1.55,
    color: AppColors.primary,
  );

  /// Poppins Regular 20, normal line height (product title on Details).
  static TextStyle get productTitle => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 20.sp,
    color: AppColors.primary,
  );

  /// Poppins Regular 14 / 1.2 (rating value, e.g. "4.8").
  static TextStyle get ratingValue => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 14.sp,
    height: 1.2,
    color: AppColors.primary,
  );

  /// Poppins Regular 12 / 1.2, secondary (review count).
  static TextStyle get ratingCount => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 12.sp,
    height: 1.2,
    color: AppColors.textSecondary,
  );

  /// Poppins Regular 16 / 1.5, secondary (long description).
  static TextStyle get description => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 16.sp,
    height: 1.5,
    color: AppColors.textSecondary,
  );

  /// Poppins Medium 12 / 1.3 (seller name).
  static TextStyle get labelSmallStrong => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w500,
    fontSize: 12.sp,
    height: 1.3,
    color: AppColors.primary,
  );

  /// Poppins Regular 12 / 1.8, secondary (e.g. "2.3k Followers").
  static TextStyle get caption => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 12.sp,
    height: 1.8,
    color: AppColors.textSecondary,
  );

  /// Poppins Regular 14 / 1.3, white (small pill button, e.g. "Follow").
  static TextStyle get buttonSmall => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 14.sp,
    height: 1.3,
    color: AppColors.onPrimary,
  );

  /// Poppins Regular 14 / 1.8, secondary ("Price" label).
  static TextStyle get priceLabel => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 14.sp,
    height: 1.8,
    color: AppColors.textSecondary,
  );

  /// Poppins SemiBold 24 / 1.3 (large price).
  static TextStyle get priceLarge => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w600,
    fontSize: 24.sp,
    height: 1.3,
    color: AppColors.primary,
  );

  /// Poppins Regular 16 / 1.3, white (icon + label button, "Add to Cart").
  static TextStyle get buttonRegular => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 16.sp,
    height: 1.3,
    color: AppColors.onPrimary,
  );

  /// Poppins Regular 14 / 1.4 (body text, e.g. an address).
  static TextStyle get bodySmall => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 14.sp,
    height: 1.4,
    color: AppColors.primary,
  );

  /// Poppins Regular 14 / 1.3 (quantity value).
  static TextStyle get quantity => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 14.sp,
    height: 1.3,
    color: AppColors.primary,
  );

  /// Poppins Medium 16 / 1.2, tracking 0.08 (summary heading/value).
  static TextStyle get summaryStrong => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w500,
    fontSize: 16.sp,
    height: 1.2,
    letterSpacing: 0.08.sp,
    color: AppColors.primary,
  );

  /// Poppins Regular 16 / 1.2, tracking 0.08, secondary (summary label).
  static TextStyle get summaryLabel => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 16.sp,
    height: 1.2,
    letterSpacing: 0.08.sp,
    color: AppColors.textSecondary,
  );

  /// Poppins Regular 20, normal line height (product name in a list card).
  static TextStyle get productNameLarge => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 20.sp,
    color: AppColors.primary,
  );

  /// Poppins Medium 14 / 1.3 (payment method title, list action).
  static TextStyle get methodTitle => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w500,
    fontSize: 14.sp,
    height: 1.3,
    color: AppColors.primary,
  );

  /// Poppins Regular 14 / 1.2, secondary (masked account detail).
  static TextStyle get methodDetail => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 14.sp,
    height: 1.2,
    color: AppColors.textSecondary,
  );

  /// Poppins Regular 16 / 20, tracking 0.08, secondary (list section
  /// caption, e.g. "Suggested Languages").
  static TextStyle get listCaption => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 16.sp,
    height: 20 / 16,
    letterSpacing: 0.08.sp,
    color: AppColors.textSecondary,
  );

  /// Poppins Regular 16 / 20, tracking 0.08, black (group caption, e.g.
  /// "Today").
  static TextStyle get groupCaption =>
      listCaption.copyWith(color: AppColors.primary);

  /// Poppins Medium 14 / 1.4 (notification title).
  static TextStyle get notificationTitle => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w500,
    fontSize: 14.sp,
    height: 1.4,
    color: AppColors.primary,
  );

  /// Poppins Regular 12 / 1.55 (notification date).
  static TextStyle get notificationDate => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 12.sp,
    height: 1.55,
    color: AppColors.primary,
  );

  /// Poppins Regular 12 / 1.55, secondary (notification message).
  static TextStyle get notificationBody =>
      notificationDate.copyWith(color: AppColors.textSecondary);

  /// Poppins Regular 14 / 1.8 (legal body text). Figma colours it black
  /// @40% at 50% layer opacity, i.e. black @20%.
  static TextStyle get legalBody => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 14.sp,
    height: 1.8,
    color: const Color(0x33000000),
  );

  /// Poppins Regular 18 / 1.55, tracking -0.36, #121212 (list title,
  /// e.g. "List your order").
  static TextStyle get listTitle => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 18.sp,
    height: 1.55,
    letterSpacing: -0.36.sp,
    color: AppColors.heading,
  );

  /// Poppins Regular 16 / 1.4, black (empty-state title).
  static TextStyle get emptyTitle => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 16.sp,
    height: 1.4,
    color: AppColors.primary,
  );

  /// Poppins Regular 16 / 1.8, secondary (FAQ answer).
  static TextStyle get faqAnswer => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 16.sp,
    height: 1.8,
    color: AppColors.textSecondary,
  );

  /// Medium 16 / 25 (segmented tab label; Figma uses Urbanist).
  static TextStyle get tabLabel => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w500,
    fontSize: 16.sp,
    height: 25 / 16,
    color: AppColors.primary,
  );

  /// Poppins Medium 18 / 1.2 (primary button label).
  static TextStyle get button => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w500,
    fontSize: 18.sp,
    height: 1.2,
    color: AppColors.onPrimary,
  );

  /// Track Order: "Courier" under the courier's name (Medium 12/1.2).
  static TextStyle get courierRole => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w500,
    fontSize: 12.sp,
    height: 1.2,
    letterSpacing: 0.06.sp,
    color: AppColors.textSecondary,
  );

  /// Track Order: "Progress of your Order" (Regular 20/1.3).
  static TextStyle get trackingTitle => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 20.sp,
    height: 1.3,
    color: AppColors.primary,
  );

  /// Track Order: step title, e.g. "On the way" (Regular 16/1.2).
  static TextStyle get stepTitle => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 16.sp,
    height: 1.2,
    color: AppColors.primary,
  );

  /// Product grid price (Favorites / AI results): Medium 16/1.3.
  static TextStyle get gridPrice => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w500,
    fontSize: 16.sp,
    height: 1.3,
    color: AppColors.primary,
  );

  /// AI Roomora: "Buy Furniture Smarter with AI" (Medium 24/36).
  static TextStyle get aiTitle => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w500,
    fontSize: 24.sp,
    height: 36 / 24,
    color: AppColors.primary,
  );

  /// AI Roomora: intro copy (Medium 16/25, #696969).
  static TextStyle get aiSubtitle => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w500,
    fontSize: 16.sp,
    height: 25 / 16,
    color: const Color(0xFF696969),
  );

  /// AI chat: "👋 Hi, Arlene!" (Medium 16/24).
  static TextStyle get aiGreeting => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w500,
    fontSize: 16.sp,
    height: 24 / 16,
    color: AppColors.primary,
  );

  /// AI chat: "Say anything..." (SemiBold 24/36).
  static TextStyle get aiHeadline => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w600,
    fontSize: 24.sp,
    height: 36 / 24,
    color: AppColors.primary,
  );

  /// AI chat: "Quick Actions" and answer headlines (SemiBold 18/27).
  static TextStyle get aiSection => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w600,
    fontSize: 18.sp,
    height: 27 / 18,
    color: AppColors.primary,
  );

  /// AI quick action title (Medium 16/24).
  static TextStyle get aiActionTitle => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w500,
    fontSize: 16.sp,
    height: 24 / 16,
    color: AppColors.primary,
  );

  /// AI quick action description (Regular 12/19, 40%).
  static TextStyle get aiActionBody => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 12.sp,
    height: 19 / 12,
    color: AppColors.textSecondary,
  );

  /// AI prompt input text (Medium 16/24).
  static TextStyle get aiPrompt => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w500,
    fontSize: 16.sp,
    height: 24 / 16,
    color: AppColors.primary,
  );

  /// Voice: "AI Roomora is Listening..." (Figma Inter 15/22 @80%).
  static TextStyle get aiListening => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 15.sp,
    height: 22 / 15,
    color: const Color(0xCC000000),
  );

  /// Voice transcript (Figma Bold 28/42; Manrope for the live phrase).
  static TextStyle get aiVoice => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w700,
    fontSize: 28.sp,
    height: 42 / 28,
    color: AppColors.primary,
  );
}

import '../../../../core/constants/app_assets.dart';

/// Copy and artwork for one onboarding page.
class OnboardingContent {
  const OnboardingContent({
    required this.screenImage,
    required this.title,
    required this.description,
  });

  /// Screenshot shown inside the device mockup.
  final String screenImage;
  final String title;
  final String description;
}

/// Ordered as in the Figma page indicator (not by frame name):
/// 04_Onboarding (1:11057) → 02_Onboarding (1:11130) → 03_Onboarding (1:11094).
/// Explicit `\n` breaks mirror the line breaks in the Figma text layers.
const List<OnboardingContent> onboardingPages = [
  OnboardingContent(
    screenImage: AppAssets.onboardingFavoritesScreen,
    title: 'Get Started with\nSmart Styling',
    description:
        'Roomora tailors interiors to you – set preferences and enjoy smart AI guidance.',
  ),
  OnboardingContent(
    screenImage: AppAssets.onboardingExploreScreen,
    title: 'Effortless Furniture Exploration',
    description:
        'Browse the latest trends and curated looks\non your home screen.',
  ),
  OnboardingContent(
    screenImage: AppAssets.onboardingAssistantScreen,
    title: 'Your Virtual\nFurniture Assistant',
    description:
        'Roomora helps you personalize interiors and transform spaces with smart AI.',
  ),
];

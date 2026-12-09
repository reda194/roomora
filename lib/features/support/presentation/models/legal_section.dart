/// A titled section of a legal document (Terms & Conditions).
class LegalSection {
  const LegalSection({required this.title, required this.paragraphs});

  final String title;
  final List<String> paragraphs;

  /// Placeholder Terms & Conditions from Figma (1:10191), which uses
  /// Lorem ipsum. Replace with the real legal text before release.
  static const List<LegalSection> placeholderTerms = [
    LegalSection(title: 'Terms', paragraphs: [_lorem, _lorem]),
    LegalSection(
      title: 'Changes to the Service and/or Terms:',
      paragraphs: [_lorem, _lorem],
    ),
  ];

  static const String _lorem =
      'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Eget ornare '
      'quam vel facilisis feugiat amet sagittis arcu, tortor. Sapien, '
      'consequat ultrices morbi orci semper sit nulla. Leo auctor ut etiam '
      'est, amet aliquet ut vivamus. Odio vulputate est id tincidunt fames.';
}

/// One question/answer on the Help & support screen.
class FaqItem {
  const FaqItem({required this.question, required this.answer});

  final String question;
  final String answer;

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return question.toLowerCase().contains(q) ||
        answer.toLowerCase().contains(q);
  }

  /// Placeholder FAQ copied from Figma (Help & support, 1:10055), which
  /// uses Lorem ipsum. Replace with real support content / CMS data.
  static const List<FaqItem> placeholders = [
    FaqItem(question: 'Lorem ipsum dolor sit amet', answer: _answer),
    FaqItem(question: 'Lorem ipsum dolor sit amet', answer: _answer),
    FaqItem(question: 'Lorem ipsum dolor sit amet', answer: _answer),
    FaqItem(question: 'Lorem ipsum dolor sit amet', answer: _answer),
    FaqItem(question: 'Lorem ipsum dolor sit amet', answer: _answer),
  ];

  static const String _answer =
      'Amet minim mollit non deserunt ullamco est sit aliqua dolor do amet '
      'sint. Velit officia consequat duis enim velit mollit. Exercitation '
      'veniam consequat sunt nostrud amet.';
}

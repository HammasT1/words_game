/// How long the words are and how many wrong guesses a round allows.
enum Difficulty {
  easy('Easy', minLength: 4, maxLength: 5, attempts: 6),
  medium('Medium', minLength: 6, maxLength: 6, attempts: 4),
  hard('Hard', minLength: 7, maxLength: 8, attempts: 3);

  const Difficulty(
    this.label, {
    required this.minLength,
    required this.maxLength,
    required this.attempts,
  });

  final String label;
  final int minLength;
  final int maxLength;
  final int attempts;

  bool allows(String word) => word.length >= minLength && word.length <= maxLength;
}

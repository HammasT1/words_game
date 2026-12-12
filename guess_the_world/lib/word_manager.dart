import 'dart:math';
import 'difficulty.dart';
import 'word_categories.dart';

class WordManager {
  WordManager({this.categories = wordCategories});

  final Map<String, List<String>> categories;
  final Random _random = Random();

  /// The category to pick words from, or null to use all of them.
  String? selectedCategory;

  /// Limits the word length.
  Difficulty difficulty = Difficulty.easy;

  String _currentCategory = '';
  String _currentWord = '';
  List<String> _displayWord = [];
  final Set<String> _usedLetters = {};

  String get currentCategory => _currentCategory;
  String get currentWord => _currentWord;
  List<String> get displayWord => _displayWord;
  Set<String> get usedLetters => _usedLetters;
  bool get isSolved => _displayWord.join() == _currentWord;

  void newWord() {
    final candidates = [
      for (final entry in categories.entries)
        if (selectedCategory == null || entry.key == selectedCategory)
          for (final word in entry.value)
            // Avoid showing the same word twice in a row.
            if (difficulty.allows(word) && word != _currentWord)
              (category: entry.key, word: word),
    ];
    final next = candidates[_random.nextInt(candidates.length)];
    _currentCategory = next.category;
    _currentWord = next.word;
    _displayWord = List.filled(_currentWord.length, '_');
    _usedLetters.clear();
  }

  /// Reveals every match for [guess] and returns whether it is in the word.
  bool checkGuess(String guess) {
    _usedLetters.add(guess);
    bool correct = false;
    for (int i = 0; i < _currentWord.length; i++) {
      if (_currentWord[i] == guess) {
        _displayWord[i] = guess;
        correct = true;
      }
    }
    return correct;
  }

  /// Reveals the first hidden letter everywhere it appears in the word.
  void showHint() {
    int hiddenIndex = _displayWord.indexOf('_');
    if (hiddenIndex != -1) {
      checkGuess(_currentWord[hiddenIndex]);
    }
  }
}
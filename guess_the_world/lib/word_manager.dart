import 'dart:math';
import 'word_categories.dart';

class WordManager {
  WordManager({this.categories = wordCategories});

  final Map<String, List<String>> categories;
  final Random _random = Random();

  /// The category to pick words from, or null to use all of them.
  String? selectedCategory;

  String _currentCategory = '';
  String _currentWord = '';
  List<String> _displayWord = [];

  String get currentCategory => _currentCategory;
  String get currentWord => _currentWord;
  List<String> get displayWord => _displayWord;
  bool get isSolved => _displayWord.join() == _currentWord;

  void newWord() {
    final candidates = [
      for (final entry in categories.entries)
        if (selectedCategory == null || entry.key == selectedCategory)
          for (final word in entry.value)
            // Avoid showing the same word twice in a row.
            if (word != _currentWord) (category: entry.key, word: word),
    ];
    final next = candidates[_random.nextInt(candidates.length)];
    _currentCategory = next.category;
    _currentWord = next.word;
    _displayWord = List.filled(_currentWord.length, '_');
  }

  /// Reveals every match for [guess] and returns whether it is in the word.
  bool checkGuess(String guess) {
    bool correct = false;
    for (int i = 0; i < _currentWord.length; i++) {
      if (_currentWord[i] == guess) {
        _displayWord[i] = guess;
        correct = true;
      }
    }
    return correct;
  }

  void showHint() {
    int hiddenIndex = _displayWord.indexOf('_');
    if (hiddenIndex != -1) {
      _displayWord[hiddenIndex] = _currentWord[hiddenIndex];
    }
  }
}
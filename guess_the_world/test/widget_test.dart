import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:guess_the_world/difficulty.dart';
import 'package:guess_the_world/game_screen.dart';
import 'package:guess_the_world/word_categories.dart';
import 'package:guess_the_world/word_manager.dart';

Future<WordManager> _startGame(WidgetTester tester) async {
  tester.view.physicalSize = const Size(320, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final words = WordManager()..difficulty = Difficulty.hard;
  await tester.pumpWidget(MaterialApp(home: GameScreen(wordManager: words)));
  return words;
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 1));
}

Finder _key(String letter) => find.byKey(ValueKey('key-$letter'));

Future<void> _guess(WidgetTester tester, String letter) async {
  await tester.ensureVisible(_key(letter));
  await tester.tap(_key(letter));
  await _settle(tester);
}

Future<void> _hint(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Hint'));
  await tester.tap(find.text('Hint'));
  await _settle(tester);
}

void main() {
  testWidgets('correct guesses are free and can win the round', (tester) async {
    final words = await _startGame(tester);

    for (final letter in words.currentWord.split('').toSet()) {
      expect(find.text('You Win!'), findsNothing);
      await _guess(tester, letter);
      expect(find.text('Attempts Left: 3'), findsOneWidget);
    }
    expect(find.text('You Win!'), findsOneWidget);
  });

  testWidgets('finishing the word with hints wins the round', (tester) async {
    await _startGame(tester);
    for (var i = 0; i < 8 && find.text('You Win!').evaluate().isEmpty; i++) {
      await _hint(tester);
    }
    expect(find.text('You Win!'), findsOneWidget);
  });

  testWidgets('three wrong guesses lose, and closing the dialog restarts',
      (tester) async {
    final words = await _startGame(tester);
    final wrong = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'
        .split('')
        .where((letter) => !words.currentWord.contains(letter))
        .take(3);
    for (final letter in wrong) {
      await _guess(tester, letter);
    }
    expect(find.text('You Lose!'), findsOneWidget);

    // Tapping outside must not dismiss the dialog.
    await tester.tapAt(const Offset(5, 5));
    await _settle(tester);
    expect(find.text('You Lose!'), findsOneWidget);

    // The system back button closes it and still starts a new round.
    await tester.binding.handlePopRoute();
    await _settle(tester);
    expect(find.text('You Lose!'), findsNothing);
    expect(find.text('Attempts Left: 3'), findsOneWidget);
  });

  testWidgets('choosing a category starts a new round from it', (tester) async {
    final words = await _startGame(tester);
    await _hint(tester);

    await tester.tap(find.text('Animals'));
    await _settle(tester);

    expect(find.text('Category: Animals'), findsOneWidget);
    expect(wordCategories['Animals'], contains(words.currentWord));
    expect(words.displayWord, everyElement('_'));
  });

  testWidgets('the layout fits a small phone in landscape', (tester) async {
    await _startGame(tester);
    tester.view.physicalSize = const Size(568, 320);
    await _settle(tester);
    expect(tester.takeException(), isNull);
  });

  test('words stay in the chosen category and never repeat in a row', () {
    final words = WordManager()..selectedCategory = 'Food';
    var previous = '';
    for (var i = 0; i < 200; i++) {
      words.newWord();
      expect(wordCategories['Food'], contains(words.currentWord));
      expect(words.currentWord, isNot(previous));
      previous = words.currentWord;
    }
  });

  test('every word is 4 to 8 capital letters and listed once', () {
    final all = wordCategories.values.expand((words) => words).toList();
    expect(all, everyElement(matches(RegExp(r'^[A-Z]{4,8}$'))));
    expect(all.toSet().length, all.length);
  });

  testWidgets('used letters turn green or red and reset next round',
      (tester) async {
    final words = WordManager(categories: const {
      'Fruits': ['BANANA'],
      'Animals': ['RABBIT'],
    })
      ..difficulty = Difficulty.medium
      ..selectedCategory = 'Fruits';
    await tester.pumpWidget(MaterialApp(home: GameScreen(wordManager: words)));
    ElevatedButton button(String letter) => tester.widget(_key(letter));
    Color? color(String letter) =>
        button(letter).style!.backgroundColor!.resolve({WidgetState.disabled});

    await _guess(tester, 'A');
    await _guess(tester, 'Z');
    expect(button('A').onPressed, isNull);
    expect(color('A'), Colors.green[700]);
    expect(button('Z').onPressed, isNull);
    expect(color('Z'), Colors.red[700]);
    expect(button('B').onPressed, isNotNull);

    // Tapping a used letter again costs nothing.
    await _guess(tester, 'Z');
    expect(find.text('Attempts Left: 3'), findsOneWidget);

    await tester.tap(find.text('Animals'));
    await _settle(tester);
    expect(button('A').onPressed, isNotNull);
    expect(button('Z').onPressed, isNotNull);
  });

  testWidgets('fast double taps count once', (tester) async {
    final words = await _startGame(tester);
    final wrong = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'
        .split('')
        .firstWhere((letter) => !words.currentWord.contains(letter));
    await tester.tap(_key(wrong));
    await tester.tap(_key(wrong));
    await _settle(tester);
    expect(find.text('Attempts Left: 2'), findsOneWidget);
  });

  test('a hint reveals every copy of the letter and marks it used', () {
    final words = WordManager(categories: const {
      'Fruits': ['BANANA'],
    })
      ..difficulty = Difficulty.medium
      ..newWord()
      ..showHint()
      ..showHint();
    expect(words.displayWord.join(), 'BA_A_A');
    expect(words.usedLetters, {'B', 'A'});
  });

  testWidgets('each difficulty sets the attempts and word length',
      (tester) async {
    final words = await _startGame(tester);
    for (final (label, attempts, lengths) in [
      ('Easy', 6, [4, 5]),
      ('Medium', 4, [6]),
      ('Hard', 3, [7, 8]),
    ]) {
      await tester.tap(find.text(label));
      await _settle(tester);
      expect(find.text('Attempts Left: $attempts'), findsOneWidget);
      expect(lengths, contains(words.currentWord.length));
      expect(words.displayWord, everyElement('_'));
    }
  });

  testWidgets('the next round keeps the chosen difficulty', (tester) async {
    final words = await _startGame(tester);
    await tester.tap(find.text('Medium'));
    await _settle(tester);
    for (final letter in words.currentWord.split('').toSet()) {
      await _guess(tester, letter);
    }
    await tester.tap(find.text('Play Again'));
    await _settle(tester);
    expect(find.text('Attempts Left: 4'), findsOneWidget);
    expect(words.currentWord.length, 6);
  });

  test('every category has at least 6 words for each difficulty', () {
    for (final MapEntry(key: category, value: words) in wordCategories.entries) {
      for (final difficulty in Difficulty.values) {
        expect(words.where(difficulty.allows).length, greaterThanOrEqualTo(6),
            reason: '$category ${difficulty.label}');
      }
    }
  });
}

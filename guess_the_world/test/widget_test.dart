import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:guess_the_world/game_screen.dart';
import 'package:guess_the_world/word_categories.dart';
import 'package:guess_the_world/word_manager.dart';

Future<WordManager> _startGame(WidgetTester tester) async {
  tester.view.physicalSize = const Size(320, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final words = WordManager();
  await tester.pumpWidget(MaterialApp(home: GameScreen(wordManager: words)));
  return words;
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 1));
}

Future<void> _guess(WidgetTester tester, String letter) async {
  await tester.enterText(find.byType(TextField), letter);
  await tester.pump();
  await tester.tap(find.text('Guess'));
  await _settle(tester);
}

Future<void> _hint(WidgetTester tester) async {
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

  testWidgets('the layout fits with the phone keyboard open', (tester) async {
    await _startGame(tester);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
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
}

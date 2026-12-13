import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:guess_the_world/achievements.dart';
import 'package:guess_the_world/achievements_screen.dart';
import 'package:guess_the_world/app_theme.dart';
import 'package:guess_the_world/confetti.dart';
import 'package:guess_the_world/difficulty.dart';
import 'package:guess_the_world/game_screen.dart';
import 'package:guess_the_world/game_sounds.dart';
import 'package:guess_the_world/game_stats.dart';
import 'package:guess_the_world/home_screen.dart';
import 'package:guess_the_world/main.dart';
import 'package:guess_the_world/splash_screen.dart';
import 'package:guess_the_world/stats_screen.dart';
import 'package:guess_the_world/word_categories.dart';
import 'package:guess_the_world/word_manager.dart';

/// Records the sounds instead of playing them.
class _FakeSounds extends GameSounds {
  final played = <GameSound>[];

  @override
  Future<void> play(GameSound sound) async {
    if (!muted) played.add(sound);
  }
}

String _wrongLetter(WordManager words) => 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'
    .split('')
    .firstWhere((letter) =>
        !words.currentWord.contains(letter) &&
        !words.usedLetters.contains(letter));

Future<WordManager> _startGame(WidgetTester tester, [GameSounds? sounds, GameStats? stats]) async {
  tester.view.physicalSize = const Size(320, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final words = WordManager()..difficulty = Difficulty.hard;
  await tester.pumpWidget(MaterialApp(
    home: GameScreen(wordManager: words, sounds: sounds ?? _FakeSounds(), stats: stats),
  ));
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
    await tester.pumpWidget(MaterialApp(
      home: GameScreen(wordManager: words, sounds: _FakeSounds()),
    ));
    ElevatedButton button(String letter) => tester.widget(_key(letter));
    Color? color(String letter) =>
        button(letter).style!.backgroundColor!.resolve({WidgetState.disabled});

    await _guess(tester, 'A');
    await _guess(tester, 'Z');
    expect(button('A').onPressed, isNull);
    expect(color('A'), AppColors.correct);
    expect(button('Z').onPressed, isNull);
    expect(color('Z'), AppColors.wrong);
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

  testWidgets('winning plays the win sound and shows confetti', (tester) async {
    final sounds = _FakeSounds();
    final words = await _startGame(tester, sounds);
    final letters = words.currentWord.split('').toSet();
    for (final letter in letters) {
      await _guess(tester, letter);
    }
    expect(sounds.played, [
      for (var i = 1; i < letters.length; i++) GameSound.correct,
      GameSound.win,
    ]);
    expect(find.byType(Confetti), findsOneWidget);

    // Confetti must not block the button.
    await tester.tap(find.text('Play Again'));
    await _settle(tester);
    expect(find.byType(Confetti), findsNothing);
  });

  testWidgets('losing plays the lose sound without confetti', (tester) async {
    final sounds = _FakeSounds();
    final words = await _startGame(tester, sounds);
    for (var i = 0; i < 3; i++) {
      await _guess(tester, _wrongLetter(words));
    }
    expect(sounds.played, [GameSound.wrong, GameSound.wrong, GameSound.lose]);
    expect(find.text('You Lose!'), findsOneWidget);
    expect(find.byType(Confetti), findsNothing);
  });

  testWidgets('a wrong guess shakes the word and then settles', (tester) async {
    final words = await _startGame(tester);
    final box = find.byType(FittedBox);
    final start = tester.getCenter(box).dx;

    await tester.tap(_key(_wrongLetter(words)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    expect(tester.getCenter(box).dx, isNot(closeTo(start, 1)));
    await _settle(tester);
    expect(tester.getCenter(box).dx, closeTo(start, 0.01));
  });

  testWidgets('the sound button mutes the game', (tester) async {
    final sounds = _FakeSounds();
    final words = await _startGame(tester, sounds);
    await tester.tap(find.byTooltip('Turn sound off'));
    await _settle(tester);
    await _guess(tester, _wrongLetter(words));
    expect(sounds.played, isEmpty);
    expect(find.byTooltip('Turn sound on'), findsOneWidget);
  });

  testWidgets('dark mode follows the phone and can be switched', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(const MyApp());
    await _passSplash(tester);
    await tester.tap(find.text('Play'));
    await _settle(tester);
    Brightness brightness() =>
        Theme.of(tester.element(find.byType(GameScreen))).brightness;
    expect(brightness(), Brightness.dark);

    await tester.tap(find.byTooltip('Use light mode'));
    await _settle(tester);
    expect(brightness(), Brightness.light);
  });

  testWidgets('the splash screen moves on to the home screen', (tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);

    await _passSplash(tester);
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('play starts a game at the chosen difficulty and back returns home',
      (tester) async {
    await _openHome(tester);
    await tester.tap(find.text('Hard'));
    await tester.pump();
    await tester.tap(find.text('Play'));
    await _settle(tester);
    expect(find.byType(GameScreen), findsOneWidget);
    expect(find.text('Attempts Left: 3'), findsOneWidget);

    // A difficulty changed during the game is kept on the home screen.
    await tester.tap(find.text('Medium'));
    await _settle(tester);
    await tester.tap(find.byType(BackButton));
    await _settle(tester);
    expect(find.byType(GameScreen), findsNothing);
    await tester.tap(find.text('Play'));
    await _settle(tester);
    expect(find.text('Attempts Left: 4'), findsOneWidget);
  });

  testWidgets('settings can mute the sound and switch dark mode', (tester) async {
    final sounds = _FakeSounds();
    bool? darkMode;
    await _openHome(tester, sounds: sounds, onDarkModeChanged: (dark) => darkMode = dark);
    await tester.tap(find.byTooltip('Settings'));
    await _settle(tester);

    await tester.tap(find.text('Sound effects'));
    await tester.pump();
    expect(sounds.muted, isTrue);

    await tester.tap(find.text('Dark mode'));
    await tester.pump();
    expect(darkMode, isTrue);
  });

  testWidgets('how to play lists the rules and every difficulty', (tester) async {
    await _openHome(tester);
    await tester.tap(find.text('How to Play'));
    await _settle(tester);
    expect(find.text('Each wrong letter costs one attempt.'), findsOneWidget);
    expect(find.text('Easy: 4–5 letters, 6 attempts'), findsOneWidget);
    expect(find.text('Medium: 6 letters, 4 attempts'), findsOneWidget);
    expect(find.text('Hard: 7–8 letters, 3 attempts'), findsOneWidget);
  });
  group('GameStats', () {
    test('counts games, wins, win rate and streaks', () {
      final stats = GameStats()
        ..recordGame(Difficulty.easy, won: true)
        ..recordGame(Difficulty.easy, won: true)
        ..recordGame(Difficulty.hard, won: false)
        ..recordGame(Difficulty.medium, won: true);
      expect(stats.played, 4);
      expect(stats.won, 3);
      expect(stats.winRate, 75);
      expect(stats.currentStreak, 1);
      expect(stats.bestStreak, 2);
      expect(stats.recordFor(Difficulty.easy).won, 2);
      expect(stats.recordFor(Difficulty.hard).played, 1);
      expect(stats.recordFor(Difficulty.hard).won, 0);

      stats.reset();
      expect(stats.played, 0);
      expect(stats.winRate, 0);
      expect(stats.bestStreak, 0);
    });

    test('are saved and loaded again', () async {
      SharedPreferences.setMockInitialValues({});
      (await GameStats.load())
        ..recordGame(Difficulty.medium, won: true)
        ..recordGame(Difficulty.medium, won: true);
      await Future<void>.delayed(Duration.zero);

      final loaded = await GameStats.load();
      expect(loaded.recordFor(Difficulty.medium).won, 2);
      expect(loaded.bestStreak, 2);
      expect(loaded.currentStreak, 2);
    });

    test('damaged saved stats start empty', () async {
      SharedPreferences.setMockInitialValues({'game_stats': 'not json'});
      final stats = await GameStats.load();
      expect(stats.played, 0);
    });
  });

  testWidgets('finishing a round records it once in the stats', (tester) async {
    final stats = GameStats();
    final words = await _startGame(tester, null, stats);
    for (final letter in 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'
        .split('')
        .where((letter) => !words.currentWord.contains(letter))
        .take(3)) {
      await _guess(tester, letter);
    }
    expect(find.text('You Lose!'), findsOneWidget);
    expect(stats.played, 1);
    expect(stats.recordFor(Difficulty.hard).played, 1);
    expect(stats.won, 0);

    await tester.tap(find.text('Play Again'));
    await _settle(tester);
    while (words.displayWord.contains('_')) {
      await _hint(tester);
    }
    expect(find.text('You Win!'), findsOneWidget);
    expect(stats.played, 2);
    expect(stats.won, 1);
    expect(stats.currentStreak, 1);
  });

  testWidgets('the stats screen shows results and can reset them', (tester) async {
    final stats = GameStats();
    await _openHome(tester, stats: stats);
    await tester.tap(find.text('Stats'));
    await _settle(tester);
    expect(find.byType(StatsScreen), findsOneWidget);
    expect(find.text('No games yet'), findsOneWidget);

    stats
      ..recordGame(Difficulty.easy, won: true)
      ..recordGame(Difficulty.easy, won: false)
      ..recordGame(Difficulty.hard, won: true);
    await _settle(tester);
    expect(find.text('67%'), findsOneWidget);
    expect(find.text('2 of 3 games won'), findsOneWidget);
    expect(find.text('1/2'), findsOneWidget);
    expect(find.text('0/0'), findsOneWidget);
    expect(find.text('1/1'), findsOneWidget);

    await tester.ensureVisible(find.text('Reset statistics'));
    await tester.tap(find.text('Reset statistics'));
    await _settle(tester);
    await tester.tap(find.text('Cancel'));
    await _settle(tester);
    expect(stats.played, 3);

    await tester.tap(find.text('Reset statistics'));
    await _settle(tester);
    await tester.tap(find.text('Reset'));
    await _settle(tester);
    expect(stats.played, 0);
    expect(find.text('No games yet'), findsOneWidget);
  });
  group('Achievements', () {
    Set<String> ids(GameStats stats) => Achievement.unlockedBy(stats).map((a) => a.id).toSet();

    test('unlock from the stats as goals are reached', () {
      final stats = GameStats();
      expect(ids(stats), isEmpty);

      stats.recordGame(Difficulty.easy, won: true, mistakes: 2, hintsUsed: 1);
      expect(ids(stats), {'first_win'});

      stats.recordGame(Difficulty.easy, won: true, mistakes: 0, hintsUsed: 1);
      expect(ids(stats), containsAll(['first_win', 'flawless']));
      expect(ids(stats), isNot(contains('no_help')));

      stats
        ..recordGame(Difficulty.medium, won: true, mistakes: 1)
        ..recordGame(Difficulty.hard, won: true, mistakes: 1);
      expect(ids(stats), containsAll(['on_fire', 'all_rounder']));

      final hardMaster = Achievement.all.firstWhere((a) => a.id == 'hard_master');
      expect(hardMaster.progress(stats), 1);
      expect(hardMaster.isUnlocked(stats), isFalse);
    });

    test('progress never goes past the goal', () {
      final stats = GameStats();
      for (var i = 0; i < 4; i++) {
        stats.recordGame(Difficulty.easy, won: true);
      }
      final firstWin = Achievement.all.firstWhere((a) => a.id == 'first_win');
      expect(firstWin.progress(stats), 1);
    });

    test('flawless and no-hint wins are saved', () async {
      SharedPreferences.setMockInitialValues({});
      (await GameStats.load()).recordGame(Difficulty.easy, won: true);
      await Future<void>.delayed(Duration.zero);
      final loaded = await GameStats.load();
      expect(loaded.flawlessWins, 1);
      expect(loaded.noHintWins, 1);
    });
  });

  testWidgets('winning a first game shows the unlocked achievements', (tester) async {
    final stats = GameStats();
    final words = await _startGame(tester, null, stats);
    while (words.displayWord.contains('_')) {
      await _hint(tester);
    }
    expect(find.text('You Win!'), findsOneWidget);
    expect(find.text('ACHIEVEMENT UNLOCKED'), findsNWidgets(2));
    expect(find.text('First Win'), findsOneWidget);
    expect(find.text('Flawless'), findsOneWidget);

    // Winning again unlocks nothing new.
    await tester.tap(find.text('Play Again'));
    await _settle(tester);
    while (words.displayWord.contains('_')) {
      await _hint(tester);
    }
    expect(find.text('You Win!'), findsOneWidget);
    expect(find.text('ACHIEVEMENT UNLOCKED'), findsNothing);
  });

  testWidgets('a wrong guess stops the round from being flawless', (tester) async {
    final stats = GameStats();
    final words = await _startGame(tester, null, stats);
    await _guess(tester, _wrongLetter(words));
    while (words.displayWord.contains('_')) {
      await _hint(tester);
    }
    expect(find.text('First Win'), findsOneWidget);
    expect(find.text('Flawless'), findsNothing);
    expect(stats.flawlessWins, 0);
  });

  testWidgets('the achievements screen shows unlocked badges and progress', (tester) async {
    final stats = GameStats();
    await _openHome(tester, stats: stats);
    expect(find.text('Achievements  0/${Achievement.all.length}'), findsOneWidget);

    stats
      ..recordGame(Difficulty.hard, won: true, mistakes: 1, hintsUsed: 1)
      ..recordGame(Difficulty.hard, won: true, mistakes: 1, hintsUsed: 1);
    await tester.pump();
    expect(find.text('Achievements  1/${Achievement.all.length}'), findsOneWidget);

    await tester.tap(find.text('Achievements  1/${Achievement.all.length}'));
    await _settle(tester);
    expect(find.byType(AchievementsScreen), findsOneWidget);
    expect(find.text('1 of ${Achievement.all.length} unlocked'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Hard Mode Master'), 100);
    expect(find.text('2/5'), findsWidgets);
  });
}

Future<void> _passSplash(WidgetTester tester) async {
  await tester.pump(SplashScreen.duration);
  await _settle(tester);
}

Future<void> _openHome(
  WidgetTester tester, {
  GameSounds? sounds,
  GameStats? stats,
  ValueChanged<bool>? onDarkModeChanged,
}) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: HomeScreen(
      sounds: sounds ?? _FakeSounds(),
      stats: stats ?? GameStats(),
      onDarkModeChanged: onDarkModeChanged,
    ),
  ));
  await _settle(tester);
}

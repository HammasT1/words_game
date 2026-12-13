import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'dart:math';
import 'achievement_badge.dart';
import 'achievements.dart';
import 'app_theme.dart';
import 'confetti.dart';
import 'difficulty.dart';
import 'game_sounds.dart';
import 'game_stats.dart';
import 'letter_keyboard.dart';
import 'word_manager.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, this.wordManager, this.sounds, this.stats, this.onDarkModeChanged});

  /// Supplies the words; tests pass their own to control them.
  final WordManager? wordManager;

  /// Plays the sound effects; tests pass their own to record them.
  final GameSounds? sounds;

  /// Records each finished round, when given.
  final GameStats? stats;

  /// Called with the new value when the player taps the dark mode button.
  final ValueChanged<bool>? onDarkModeChanged;

  @override
  _GameScreenState createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  late final WordManager _wordManager = widget.wordManager ?? WordManager();
  late final GameSounds _sounds = widget.sounds ?? GameSounds();
  late int _attemptsLeft = _wordManager.difficulty.attempts;
  int _hintsUsed = 0;
  late AnimationController _controllerAnimation;
  late Animation<double> _animation;
  late final AnimationController _shakeController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );

  @override
  void initState() {
    super.initState();
    _wordManager.newWord();
    _controllerAnimation = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..repeat(reverse: true);
    _animation = Tween<double>(begin: 0, end: 10).animate(_controllerAnimation);
  }

  @override
  void dispose() {
    _controllerAnimation.dispose();
    _shakeController.dispose();
    if (widget.sounds == null) _sounds.dispose();
    super.dispose();
  }

  bool get _isRoundOver => _wordManager.isSolved || _attemptsLeft <= 0;

  void _guessLetter(String letter) {
    // Ignore fast extra taps made before the screen has updated.
    if (_isRoundOver || _wordManager.usedLetters.contains(letter)) return;
    final correct = _wordManager.checkGuess(letter);
    setState(() {
      if (!correct) _attemptsLeft--;
    });
    _playFeedback(correct: correct);
    _checkRoundOver();
    _triggerBounce();
  }

  void _showHint() {
    if (_isRoundOver) return;
    setState(() {
      _wordManager.showHint();
      _hintsUsed++;
    });
    _playFeedback(correct: true);
    _checkRoundOver();
    _triggerBounce();
  }

  void _playFeedback({required bool correct}) {
    if (correct) {
      HapticFeedback.lightImpact();
    } else {
      HapticFeedback.heavyImpact();
      if (!MediaQuery.disableAnimationsOf(context)) _shakeController.forward(from: 0);
    }
    _sounds.play(switch ((_isRoundOver, correct)) {
      (true, true) => GameSound.win,
      (true, false) => GameSound.lose,
      (false, true) => GameSound.correct,
      (false, false) => GameSound.wrong,
    });
  }

  void _toggleSound() {
    setState(() => _sounds.muted = !_sounds.muted);
    if (_sounds.muted) _sounds.stop();
  }

  void _checkRoundOver() {
    if (!_isRoundOver) return;
    final unlocked = _recordRound();
    if (_wordManager.isSolved) {
      _showDialog('You Win!', 'Congratulations, you guessed the word!', confetti: true, unlocked: unlocked);
    } else {
      _showDialog('You Lose!', 'The word was ${_wordManager.currentWord}.', unlocked: unlocked);
    }
  }

  /// Adds the finished round to the stats and returns the achievements it unlocked.
  List<Achievement> _recordRound() {
    final stats = widget.stats;
    if (stats == null) return const [];
    final before = Achievement.unlockedBy(stats);
    final difficulty = _wordManager.difficulty;
    stats.recordGame(
      difficulty,
      won: _wordManager.isSolved,
      mistakes: difficulty.attempts - _attemptsLeft,
      hintsUsed: _hintsUsed,
    );
    final unlocked = Achievement.all
        .where((a) => !before.contains(a) && a.isUnlocked(stats))
        .toList();
    if (unlocked.isNotEmpty) HapticFeedback.mediumImpact();
    return unlocked;
  }

  Future<void> _showDialog(
    String title,
    String message, {
    bool confetti = false,
    List<Achievement> unlocked = const [],
  }) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => Stack(
        children: [
          AlertDialog(
            title: Text(title, textAlign: TextAlign.center),
            content: Text(message, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
            actionsAlignment: MainAxisAlignment.center,
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Play Again'),
              ),
            ],
          ),
          if (confetti && !MediaQuery.disableAnimationsOf(context))
            const Positioned.fill(child: Confetti()),
          if (unlocked.isNotEmpty)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          for (var i = 0; i < unlocked.length; i++)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: AchievementUnlockedBanner(
                                title: unlocked[i].title,
                                description: unlocked[i].description,
                                icon: unlocked[i].icon,
                                delay: Duration(milliseconds: 300 + 250 * i),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    // Runs however the dialog was closed, including the system back button.
    if (!mounted) return;
    _startRound();
  }

  void _startRound() {
    setState(() {
      _wordManager.newWord();
      _attemptsLeft = _wordManager.difficulty.attempts;
      _hintsUsed = 0;
    });
  }

  void _selectCategory(String? category) {
    if (category == _wordManager.selectedCategory) return;
    _wordManager.selectedCategory = category;
    _startRound();
  }

  void _selectDifficulty(Difficulty difficulty) {
    _wordManager.difficulty = difficulty;
    _startRound();
  }

  bool get _isDark => Theme.of(context).brightness == Brightness.dark;


  Widget _buildDifficultyPicker() {
    return SegmentedButton<Difficulty>(
      showSelectedIcon: false,
      segments: [
        for (final difficulty in Difficulty.values)
          ButtonSegment(value: difficulty, label: Text(difficulty.label)),
      ],
      selected: {_wordManager.difficulty},
      onSelectionChanged: (selection) => _selectDifficulty(selection.single),
    );
  }

  Widget _buildCategoryPicker() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          for (final category in <String?>[null, ..._wordManager.categories.keys])
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: ChoiceChip(
                label: Text(
                  category ?? 'All',
                  style: _wordManager.selectedCategory == category
                      ? TextStyle(color: Theme.of(context).colorScheme.onPrimary)
                      : null,
                ),
                selected: _wordManager.selectedCategory == category,
                onSelected: (_) => _selectCategory(category),
              ),
            ),
        ],
      ),
    );
  }

  void _triggerBounce() {
    _controllerAnimation.forward(from: 0);
  }

  Widget _buildAttempts(GameColors colors) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, -_animation.value),
        child: child,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: colors.attempts.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: colors.attempts.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.favorite_rounded, color: colors.attempts, size: 22),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'Attempts Left: $_attemptsLeft',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: colors.attempts),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTile(String letter, GameColors colors) {
    final hidden = letter == '_';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        width: 50,
        height: 58,
        decoration: BoxDecoration(
          color: hidden ? colors.emptyTile : colors.tile,
          borderRadius: BorderRadius.circular(14),
          border: hidden ? Border.all(color: Colors.white.withValues(alpha: 0.35), width: 1.5) : null,
          boxShadow: hidden
              ? null
              : [BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 8, offset: const Offset(0, 4))],
        ),
        child: Center(
          child: Text(
            hidden ? '' : letter,
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: colors.tileText),
          ),
        ),
      ),
    );
  }

  Widget _buildWordPanel(GameColors colors) {
    return AnimatedBuilder(
      animation: _shakeController,
      builder: (context, child) {
        final t = _shakeController.value;
        return Transform.translate(
          offset: Offset(sin(t * pi * 6) * 10 * (1 - t), 0),
          child: child,
        );
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 22),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: colors.wordPanel,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: colors.wordPanel.last.withValues(alpha: 0.4),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          children: [
            Text(
              'Category: ${_wordManager.currentCategory}',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                letterSpacing: 1,
                color: Colors.white.withValues(alpha: 0.8),
              ),
            ),
            const SizedBox(height: 14),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [for (final letter in _wordManager.displayWord) _buildTile(letter, colors)],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHintButton() {
    final canHint = _wordManager.displayWord.contains('_');
    return AnimatedOpacity(
      opacity: canHint ? 1.0 : 0.5,
      duration: const Duration(milliseconds: 300),
      child: FilledButton.icon(
        onPressed: canHint ? _showHint : null,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.amber,
          foregroundColor: Colors.white,
          elevation: 4,
          shadowColor: AppColors.amber.withValues(alpha: 0.5),
        ),
        icon: const Icon(Icons.lightbulb_rounded),
        label: const Text('Hint'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = GameColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors.background,
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Guess the Word'),
          actions: [
            IconButton(
              tooltip: _sounds.muted ? 'Turn sound on' : 'Turn sound off',
              icon: Icon(_sounds.muted ? Icons.volume_off_rounded : Icons.volume_up_rounded),
              onPressed: _toggleSound,
            ),
            if (widget.onDarkModeChanged != null)
              IconButton(
                tooltip: _isDark ? 'Use light mode' : 'Use dark mode',
                icon: Icon(_isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
                onPressed: () => widget.onDarkModeChanged!(!_isDark),
              ),
          ],
        ),
        body: Column(
          children: [
            _buildCategoryPicker(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildDifficultyPicker(),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildAttempts(colors),
                      const SizedBox(height: 20),
                      _buildWordPanel(colors),
                      const SizedBox(height: 28),
                      LetterKeyboard(
                        word: _wordManager.currentWord,
                        usedLetters: _wordManager.usedLetters,
                        onLetter: _guessLetter,
                      ),
                      const SizedBox(height: 20),
                      _buildHintButton(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

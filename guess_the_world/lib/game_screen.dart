import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'dart:math';
import 'confetti.dart';
import 'difficulty.dart';
import 'game_sounds.dart';
import 'letter_keyboard.dart';
import 'word_manager.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, this.wordManager, this.sounds, this.onDarkModeChanged});

  /// Supplies the words; tests pass their own to control them.
  final WordManager? wordManager;

  /// Plays the sound effects; tests pass their own to record them.
  final GameSounds? sounds;

  /// Called with the new value when the player taps the dark mode button.
  final ValueChanged<bool>? onDarkModeChanged;

  @override
  _GameScreenState createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  late final WordManager _wordManager = widget.wordManager ?? WordManager();
  late final GameSounds _sounds = widget.sounds ?? GameSounds();
  late int _attemptsLeft = _wordManager.difficulty.attempts;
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
    if (_wordManager.isSolved) {
      _showDialog('You Win!', 'Congratulations, you guessed the word!', confetti: true);
    } else if (_attemptsLeft <= 0) {
      _showDialog('You Lose!', 'The word was ${_wordManager.currentWord}.');
    }
  }

  Future<void> _showDialog(String title, String message, {bool confetti = false}) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => Stack(
        children: [
          AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            title: Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: _accentColor)),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Play Again', style: TextStyle(color: _accentColor)),
              ),
            ],
          ),
          if (confetti && !MediaQuery.disableAnimationsOf(context))
            const Positioned.fill(child: Confetti()),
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

  Color get _accentColor => _isDark ? Colors.blue[200]! : Colors.blue[900]!;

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
                label: Text(category ?? 'All'),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Guess the Word', style: TextStyle(color: Colors.white, fontSize: 22)),
        backgroundColor: Colors.blue[800],
        elevation: 4,
        shadowColor: Colors.black26,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: _sounds.muted ? 'Turn sound on' : 'Turn sound off',
            icon: Icon(_sounds.muted ? Icons.volume_off : Icons.volume_up),
            onPressed: _toggleSound,
          ),
          if (widget.onDarkModeChanged != null)
            IconButton(
              tooltip: _isDark ? 'Use light mode' : 'Use dark mode',
              icon: Icon(_isDark ? Icons.light_mode : Icons.dark_mode),
              onPressed: () => widget.onDarkModeChanged!(!_isDark),
            ),
        ],
      ),
      body: Column(
        children: [
          _buildCategoryPicker(),
          _buildDifficultyPicker(),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedBuilder(
                      animation: _animation,
                      builder: (context, child) {
                        return Transform.translate(
                          offset: Offset(0, -_animation.value),
                          child: Text(
                            'Attempts Left: $_attemptsLeft',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.redAccent,
                              shadows: [Shadow(color: Colors.black26, offset: Offset(1, 1), blurRadius: 2)],
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Category: ${_wordManager.currentCategory}',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: _accentColor),
                    ),
                    const SizedBox(height: 20),
                    AnimatedBuilder(
                      animation: _shakeController,
                      builder: (context, child) {
                        final t = _shakeController.value;
                        return Transform.translate(
                          offset: Offset(sin(t * pi * 6) * 10 * (1 - t), 0),
                          child: child,
                        );
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: _isDark
                                ? [Colors.blue[800]!, Colors.blue[900]!]
                                : [Colors.blue[200]!, Colors.blue[400]!],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(color: Colors.blue[700]!.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4)),
                          ],
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: _wordManager.displayWord.map((letter) => Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6.0),
                              child: Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                  color: _isDark ? Colors.grey[900] : Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: Colors.blue[700]!, width: 2),
                                  boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.3), blurRadius: 4)],
                                ),
                                child: Center(
                                  child: Text(
                                    letter,
                                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: _accentColor),
                                  ),
                                ),
                              ),
                            )).toList(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),
                    LetterKeyboard(
                      word: _wordManager.currentWord,
                      usedLetters: _wordManager.usedLetters,
                      onLetter: _guessLetter,
                    ),
                    const SizedBox(height: 20),
                    AnimatedOpacity(
                      opacity: _wordManager.displayWord.contains('_') ? 1.0 : 0.5,
                      duration: const Duration(milliseconds: 300),
                      child: ElevatedButton(
                        onPressed: _wordManager.displayWord.contains('_') ? _showHint : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green[700],
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: const Text('Hint', style: TextStyle(color: Colors.white, fontSize: 16)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
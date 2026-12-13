import 'package:flutter/material.dart';
import 'achievements.dart';
import 'achievements_screen.dart';
import 'app_logo.dart';
import 'app_theme.dart';
import 'difficulty.dart';
import 'game_screen.dart';
import 'game_sounds.dart';
import 'game_stats.dart';
import 'stats_screen.dart';
import 'word_manager.dart';

/// The main menu: pick a difficulty and play, or open the rules or settings.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.sounds,
    required this.stats,
    this.onDarkModeChanged,
    this.createWordManager,
  });

  /// Shared with the game, so muting here mutes it there too.
  final GameSounds sounds;

  /// The player's results; the game adds to them and the stats screen shows them.
  final GameStats stats;

  /// Called with the new value when the player switches dark mode.
  final ValueChanged<bool>? onDarkModeChanged;

  /// Makes the words for a new game; tests pass their own.
  final WordManager Function()? createWordManager;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  Difficulty _difficulty = Difficulty.easy;

  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  late final AnimationController _float = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _entrance.dispose();
    _float.dispose();
    super.dispose();
  }

  Future<void> _play() async {
    final words = (widget.createWordManager ?? WordManager.new)()..difficulty = _difficulty;
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (context) => GameScreen(
        wordManager: words,
        sounds: widget.sounds,
        stats: widget.stats,
        onDarkModeChanged: widget.onDarkModeChanged,
      ),
    ));
    // Keep any difficulty the player picked during the game.
    if (mounted) setState(() => _difficulty = words.difficulty);
  }

  void _showStats() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (context) => StatsScreen(stats: widget.stats),
    ));
  }

  void _showAchievements() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (context) => AchievementsScreen(stats: widget.stats),
    ));
  }

  void _showSettings() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) {
          final dark = Theme.of(context).brightness == Brightness.dark;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const _SheetTitle('Settings'),
                  SwitchListTile(
                    secondary: const Icon(Icons.volume_up_rounded),
                    title: const Text('Sound effects'),
                    value: !widget.sounds.muted,
                    onChanged: (on) {
                      setSheetState(() => widget.sounds.muted = !on);
                      if (!on) widget.sounds.stop();
                    },
                  ),
                  if (widget.onDarkModeChanged != null)
                    SwitchListTile(
                      secondary: const Icon(Icons.dark_mode_rounded),
                      title: const Text('Dark mode'),
                      value: dark,
                      onChanged: widget.onDarkModeChanged,
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showHowToPlay() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _SheetTitle('How to Play'),
              const _Rule(Icons.category_rounded, 'Pick a category and a difficulty.'),
              const _Rule(Icons.keyboard_rounded, 'Tap letters to guess. Right letters fill the tiles.'),
              const _Rule(Icons.favorite_rounded, 'Each wrong letter costs one attempt.'),
              const _Rule(Icons.lightbulb_rounded, 'Stuck? A hint shows one letter for free.'),
              const _Rule(Icons.emoji_events_rounded, 'Fill every tile before your attempts run out to win.'),
              const SizedBox(height: 8),
              for (final difficulty in Difficulty.values)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    '${difficulty.label}: ${_lengthText(difficulty)} letters, '
                    '${difficulty.attempts} attempts',
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  static String _lengthText(Difficulty d) =>
      d.minLength == d.maxLength ? '${d.minLength}' : '${d.minLength}–${d.maxLength}';

  /// Fades and slides [child] in during its part of the entrance animation.
  Widget _enter(double start, Widget child) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final animation = CurvedAnimation(
      parent: _entrance,
      curve: Interval(start, (start + 0.5).clamp(0, 1), curve: Curves.easeOutCubic),
    );
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) => Opacity(
        opacity: animation.value,
        child: Transform.translate(offset: Offset(0, 24 * (1 - animation.value)), child: child),
      ),
      child: child,
    );
  }

  Widget _buildLogoCard(GameColors colors) {
    final still = MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: _float,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, still ? 0 : -6 * Curves.easeInOut.transform(_float.value)),
        child: child,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 26),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: colors.wordPanel,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: colors.wordPanel.last.withValues(alpha: 0.4),
              blurRadius: 30,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: const AppLogo(tileSize: 48),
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
          actions: [
            IconButton(
              tooltip: 'Settings',
              icon: const Icon(Icons.settings_rounded),
              onPressed: _showSettings,
            ),
          ],
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _enter(0, _buildLogoCard(colors)),
                  const SizedBox(height: 28),
                  _enter(
                    0.1,
                    Text(
                      'Guess the Word',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: colors.accent),
                    ),
                  ),
                  const SizedBox(height: 4),
                  _enter(
                    0.15,
                    Text(
                      'Find the hidden word, one letter at a time.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 15, color: colors.accent.withValues(alpha: 0.7)),
                    ),
                  ),
                  const SizedBox(height: 36),
                  _enter(
                    0.25,
                    Column(
                      children: [
                        Text(
                          'DIFFICULTY',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 2,
                            color: colors.accent.withValues(alpha: 0.7),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SegmentedButton<Difficulty>(
                          showSelectedIcon: false,
                          segments: [
                            for (final difficulty in Difficulty.values)
                              ButtonSegment(value: difficulty, label: Text(difficulty.label)),
                          ],
                          selected: {_difficulty},
                          onSelectionChanged: (selection) =>
                              setState(() => _difficulty = selection.single),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  _enter(
                    0.35,
                    SizedBox(
                      width: double.infinity,
                      height: 58,
                      child: FilledButton.icon(
                        onPressed: _play,
                        style: FilledButton.styleFrom(
                          elevation: 6,
                          shadowColor: AppColors.indigo.withValues(alpha: 0.5),
                          textStyle: const TextStyle(fontFamily: 'Poppins', fontSize: 20, fontWeight: FontWeight.w800),
                        ),
                        icon: const Icon(Icons.play_arrow_rounded, size: 30),
                        label: const Text('Play'),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _enter(
                    0.45,
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 52,
                            child: OutlinedButton.icon(
                              onPressed: _showHowToPlay,
                              icon: const Icon(Icons.help_outline_rounded),
                              label: const Text('How to Play'),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SizedBox(
                            height: 52,
                            child: OutlinedButton.icon(
                              onPressed: _showStats,
                              icon: const Icon(Icons.bar_chart_rounded),
                              label: const Text('Stats'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _enter(
                    0.55,
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ListenableBuilder(
                        listenable: widget.stats,
                        builder: (context, _) => OutlinedButton.icon(
                          onPressed: _showAchievements,
                          icon: const Icon(Icons.emoji_events_rounded, color: AppColors.amber),
                          label: Text(
                            'Achievements  ${Achievement.unlockedBy(widget.stats).length}/${Achievement.all.length}',
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SheetTitle extends StatelessWidget {
  const _SheetTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Center(
        child: Text(
          text,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: GameColors.of(context).accent,
          ),
        ),
      ),
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: primary, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 15))),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'difficulty.dart';
import 'game_stats.dart';

/// The player's results: totals, streaks and games won at each difficulty.
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key, required this.stats});

  final GameStats stats;

  Future<void> _confirmReset(BuildContext context) async {
    final reset = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset statistics?', textAlign: TextAlign.center),
        content: const Text(
          'All your games, wins and streaks will be cleared. This cannot be undone.',
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.wrong),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (reset ?? false) stats.reset();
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
        appBar: AppBar(title: const Text('Statistics')),
        body: ListenableBuilder(
          listenable: stats,
          builder: (context, _) => Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: stats.played == 0 ? _buildEmpty(colors) : _buildStats(context, colors),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmpty(GameColors colors) {
    return Column(
      children: [
        Icon(Icons.bar_chart_rounded, size: 72, color: colors.accent.withValues(alpha: 0.4)),
        const SizedBox(height: 16),
        Text(
          'No games yet',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: colors.accent),
        ),
        const SizedBox(height: 6),
        Text(
          'Play a round and your results will show up here.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, color: colors.accent.withValues(alpha: 0.7)),
        ),
      ],
    );
  }

  Widget _buildStats(BuildContext context, GameColors colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _WinRateCard(stats: stats),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(child: _StatTile(icon: Icons.sports_esports_rounded, value: stats.played, label: 'Played')),
            const SizedBox(width: 12),
            Expanded(child: _StatTile(icon: Icons.emoji_events_rounded, value: stats.won, label: 'Won')),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _StatTile(
                icon: Icons.local_fire_department_rounded,
                value: stats.currentStreak,
                label: 'Streak',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatTile(icon: Icons.military_tech_rounded, value: stats.bestStreak, label: 'Best streak'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _DifficultyChart(stats: stats),
        const SizedBox(height: 20),
        Center(
          child: TextButton.icon(
            onPressed: () => _confirmReset(context),
            style: TextButton.styleFrom(foregroundColor: AppColors.wrong),
            icon: const Icon(Icons.restart_alt_rounded),
            label: const Text('Reset statistics'),
          ),
        ),
      ],
    );
  }
}

/// A white (or dark) rounded card used by every block on the screen.
class _Card extends StatelessWidget {
  const _Card({required this.child, this.padding = const EdgeInsets.all(16)});

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final colors = GameColors.of(context);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: colors.key,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: AppColors.indigo.withValues(alpha: 0.08), blurRadius: 16, offset: const Offset(0, 6)),
        ],
      ),
      child: child,
    );
  }
}

/// The headline number: the share of games won, with a ring that fills to it.
class _WinRateCard extends StatelessWidget {
  const _WinRateCard({required this.stats});

  final GameStats stats;

  @override
  Widget build(BuildContext context) {
    final colors = GameColors.of(context);
    final still = MediaQuery.disableAnimationsOf(context);
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: colors.wordPanel, begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: colors.wordPanel.last.withValues(alpha: 0.35), blurRadius: 24, offset: const Offset(0, 10)),
        ],
      ),
      child: Row(
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: stats.winRate / 100),
            duration: still ? Duration.zero : const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => SizedBox(
              width: 96,
              height: 96,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CircularProgressIndicator(
                    value: value,
                    strokeWidth: 9,
                    strokeCap: StrokeCap.round,
                    color: Colors.white,
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                  ),
                  Center(
                    child: Text(
                      '${(value * 100).round()}%',
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Win rate',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white),
                ),
                const SizedBox(height: 2),
                Text(
                  '${stats.won} of ${stats.played} games won',
                  style: TextStyle(fontSize: 14, color: Colors.white.withValues(alpha: 0.85)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.icon, required this.value, required this.label});

  final IconData icon;
  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = GameColors.of(context);
    final primary = Theme.of(context).colorScheme.primary;
    return _Card(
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
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$value',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: colors.accent, height: 1.1),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: colors.accent.withValues(alpha: 0.7)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One bar per difficulty: the track is games played, the fill is games won,
/// both on the same scale so the bars can be compared.
class _DifficultyChart extends StatelessWidget {
  const _DifficultyChart({required this.stats});

  final GameStats stats;

  @override
  Widget build(BuildContext context) {
    final colors = GameColors.of(context);
    // Bar colors checked for lightness and contrast against each card surface.
    final primary = Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF818CF8)
        : AppColors.indigo;
    final maxPlayed = Difficulty.values
        .map((d) => stats.recordFor(d).played)
        .fold(1, (a, b) => a > b ? a : b);
    final muted = colors.accent.withValues(alpha: 0.7);

    Widget legend(Color color, String text) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
            ),
            const SizedBox(width: 6),
            Text(text, style: TextStyle(fontSize: 12, color: muted)),
          ],
        );

    return _Card(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Wins by difficulty',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: colors.accent),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 14,
            children: [legend(primary, 'Won'), legend(primary.withValues(alpha: 0.18), 'Played')],
          ),
          const SizedBox(height: 10),
          for (final difficulty in Difficulty.values)
            _DifficultyBar(
              label: difficulty.label,
              record: stats.recordFor(difficulty),
              maxPlayed: maxPlayed,
              color: primary,
              textColor: colors.accent,
            ),
        ],
      ),
    );
  }
}

class _DifficultyBar extends StatelessWidget {
  const _DifficultyBar({
    required this.label,
    required this.record,
    required this.maxPlayed,
    required this.color,
    required this.textColor,
  });

  final String label;
  final DifficultyRecord record;
  final int maxPlayed;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final rate = record.played == 0 ? 0 : (record.won * 100 / record.played).round();
    return Tooltip(
      message: '$label: ${record.won} won of ${record.played} played ($rate%)',
      triggerMode: TooltipTriggerMode.tap,
      child: Padding(
        // The padding makes the tap target taller than the bar.
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            SizedBox(
              width: 76,
              child: Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textColor)),
            ),
            Expanded(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: still ? Duration.zero : const Duration(milliseconds: 800),
                curve: Curves.easeOutCubic,
                builder: (context, t, _) => LayoutBuilder(
                  builder: (context, constraints) {
                    final full = constraints.maxWidth;
                    double width(int count) => count == 0 ? 0 : full * count / maxPlayed * t;
                    return SizedBox(
                      height: 14,
                      child: Stack(
                        children: [
                          Container(
                            width: width(record.played),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          Container(
                            width: width(record.won),
                            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
            SizedBox(
              width: 52,
              child: Text(
                '${record.won}/${record.played}',
                textAlign: TextAlign.right,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: textColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

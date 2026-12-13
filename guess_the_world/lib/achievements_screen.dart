import 'package:flutter/material.dart';
import 'achievement_badge.dart';
import 'achievements.dart';
import 'app_theme.dart';
import 'game_stats.dart';

/// Every achievement: gold when unlocked, with progress towards the rest.
class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key, required this.stats});

  final GameStats stats;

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
        appBar: AppBar(title: const Text('Achievements')),
        body: ListenableBuilder(
          listenable: stats,
          builder: (context, _) {
            final unlocked = Achievement.unlockedBy(stats).length;
            final total = Achievement.all.length;
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  children: [
                    _Summary(unlocked: unlocked, total: total),
                    const SizedBox(height: 16),
                    for (final achievement in Achievement.all)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _AchievementCard(achievement: achievement, stats: stats),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.unlocked, required this.total});

  final int unlocked;
  final int total;

  @override
  Widget build(BuildContext context) {
    final colors = GameColors.of(context);
    final still = MediaQuery.disableAnimationsOf(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: colors.wordPanel, begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: colors.wordPanel.last.withValues(alpha: 0.35), blurRadius: 24, offset: const Offset(0, 10)),
        ],
      ),
      child: Row(
        children: [
          AchievementBadge(icon: Icons.emoji_events_rounded, unlocked: unlocked > 0, size: 64),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$unlocked of $total unlocked',
                  style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: Colors.white),
                ),
                const SizedBox(height: 10),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: total == 0 ? 0 : unlocked / total),
                  duration: still ? Duration.zero : const Duration(milliseconds: 900),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) => ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: value,
                      minHeight: 10,
                      color: const Color(0xFFFCD34D),
                      backgroundColor: Colors.white.withValues(alpha: 0.2),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AchievementCard extends StatelessWidget {
  const _AchievementCard({required this.achievement, required this.stats});

  final Achievement achievement;
  final GameStats stats;

  @override
  Widget build(BuildContext context) {
    final colors = GameColors.of(context);
    final unlocked = achievement.isUnlocked(stats);
    final progress = achievement.progress(stats);
    final primary = Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.key,
        borderRadius: BorderRadius.circular(20),
        border: unlocked ? Border.all(color: AppColors.amber.withValues(alpha: 0.6), width: 1.5) : null,
        boxShadow: [
          BoxShadow(color: AppColors.indigo.withValues(alpha: 0.08), blurRadius: 16, offset: const Offset(0, 6)),
        ],
      ),
      child: Row(
        children: [
          AchievementBadge(icon: achievement.icon, unlocked: unlocked),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  achievement.title,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: colors.accent),
                ),
                Text(
                  achievement.description,
                  style: TextStyle(fontSize: 13, color: colors.accent.withValues(alpha: 0.7)),
                ),
                if (!unlocked && achievement.goal > 1) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: progress / achievement.goal,
                            minHeight: 6,
                            color: primary,
                            backgroundColor: primary.withValues(alpha: 0.15),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '$progress/${achievement.goal}',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: colors.accent),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (unlocked)
            const Padding(
              padding: EdgeInsets.only(left: 8),
              child: Icon(Icons.check_circle_rounded, color: AppColors.correct, semanticLabel: 'Unlocked'),
            ),
        ],
      ),
    );
  }
}

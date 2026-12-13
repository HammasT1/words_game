import 'package:flutter/material.dart';
import 'difficulty.dart';
import 'game_stats.dart';

/// A goal the player unlocks by reaching [goal] on what [progressOf] measures.
///
/// Achievements are worked out from the stats, so earlier games count too and
/// resetting the stats locks them again.
@immutable
class Achievement {
  const Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.goal,
    required this.progressOf,
  });

  final String id;
  final String title;
  final String description;
  final IconData icon;
  final int goal;
  final int Function(GameStats stats) progressOf;

  /// How far along the player is, capped at [goal].
  int progress(GameStats stats) => progressOf(stats).clamp(0, goal);

  bool isUnlocked(GameStats stats) => progressOf(stats) >= goal;

  /// Every achievement, in the order the screen shows them.
  static final all = <Achievement>[
    Achievement(
      id: 'first_win',
      title: 'First Win',
      description: 'Win your first game.',
      icon: Icons.emoji_events_rounded,
      goal: 1,
      progressOf: (s) => s.won,
    ),
    Achievement(
      id: 'regular',
      title: 'Regular',
      description: 'Play 10 games.',
      icon: Icons.sports_esports_rounded,
      goal: 10,
      progressOf: (s) => s.played,
    ),
    Achievement(
      id: 'dedicated',
      title: 'Dedicated',
      description: 'Play 50 games.',
      icon: Icons.favorite_rounded,
      goal: 50,
      progressOf: (s) => s.played,
    ),
    Achievement(
      id: 'on_fire',
      title: 'On Fire',
      description: 'Win 3 games in a row.',
      icon: Icons.local_fire_department_rounded,
      goal: 3,
      progressOf: (s) => s.bestStreak,
    ),
    Achievement(
      id: 'unstoppable',
      title: 'Unstoppable',
      description: 'Win 10 games in a row.',
      icon: Icons.bolt_rounded,
      goal: 10,
      progressOf: (s) => s.bestStreak,
    ),
    Achievement(
      id: 'flawless',
      title: 'Flawless',
      description: 'Win without a single wrong guess.',
      icon: Icons.diamond_rounded,
      goal: 1,
      progressOf: (s) => s.flawlessWins,
    ),
    Achievement(
      id: 'no_help',
      title: 'No Help Needed',
      description: 'Win 5 games without using a hint.',
      icon: Icons.psychology_rounded,
      goal: 5,
      progressOf: (s) => s.noHintWins,
    ),
    Achievement(
      id: 'hard_master',
      title: 'Hard Mode Master',
      description: 'Win 5 games on Hard.',
      icon: Icons.military_tech_rounded,
      goal: 5,
      progressOf: (s) => s.recordFor(Difficulty.hard).won,
    ),
    Achievement(
      id: 'all_rounder',
      title: 'All-Rounder',
      description: 'Win a game at every difficulty.',
      icon: Icons.workspace_premium_rounded,
      goal: Difficulty.values.length,
      progressOf: (s) => Difficulty.values.where((d) => s.recordFor(d).won > 0).length,
    ),
  ];

  /// The achievements [stats] has unlocked.
  static Set<Achievement> unlockedBy(GameStats stats) =>
      all.where((a) => a.isUnlocked(stats)).toSet();
}

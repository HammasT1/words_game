import 'package:flutter/material.dart';
import 'app_theme.dart';

/// Gold gradient for unlocked badges.
const _gold = [Color(0xFFFCD34D), Color(0xFFF59E0B)];

/// The round medal that shows an achievement's icon, gold when unlocked.
class AchievementBadge extends StatelessWidget {
  const AchievementBadge({super.key, required this.icon, required this.unlocked, this.size = 56});

  final IconData icon;
  final bool unlocked;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = GameColors.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: unlocked
            ? const LinearGradient(colors: _gold, begin: Alignment.topLeft, end: Alignment.bottomRight)
            : null,
        color: unlocked ? null : colors.accent.withValues(alpha: 0.1),
        border: Border.all(
          color: unlocked ? Colors.white.withValues(alpha: 0.7) : colors.accent.withValues(alpha: 0.15),
          width: size * 0.05,
        ),
        boxShadow: unlocked
            ? [BoxShadow(color: AppColors.amber.withValues(alpha: 0.45), blurRadius: size * 0.3, offset: Offset(0, size * 0.08))]
            : null,
      ),
      child: Icon(
        unlocked ? icon : Icons.lock_rounded,
        size: size * 0.5,
        color: unlocked ? Colors.white : colors.accent.withValues(alpha: 0.35),
      ),
    );
  }
}

/// The "Achievement unlocked" card that drops in at the end of a round.
class AchievementUnlockedBanner extends StatelessWidget {
  const AchievementUnlockedBanner({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    this.delay = Duration.zero,
  });

  final String title;
  final String description;
  final IconData icon;

  /// Waits this long before dropping in, so several banners arrive one by one.
  final Duration delay;

  static const _duration = Duration(milliseconds: 700);

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final total = delay + _duration;
    final start = delay.inMilliseconds / total.inMilliseconds;
    final card = _buildCard(context);
    if (still) return card;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: total,
      builder: (context, t, child) {
        final local = ((t - start) / (1 - start)).clamp(0.0, 1.0);
        final slide = Curves.easeOutBack.transform(local);
        return Opacity(
          opacity: Curves.easeOut.transform(local),
          child: Transform.translate(offset: Offset(0, -60 * (1 - slide)), child: child),
        );
      },
      child: card,
    );
  }

  Widget _buildCard(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 18, 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF312E81), Color(0xFF4C1D95)]),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _gold.first.withValues(alpha: 0.6), width: 1.5),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 8))],
        ),
        child: Row(
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: still ? 1 : 0, end: 1),
              duration: still ? Duration.zero : delay + const Duration(milliseconds: 1100),
              builder: (context, t, child) {
                final start = still ? 0.0 : (delay.inMilliseconds + 300) / (delay.inMilliseconds + 1100);
                final local = ((t - start) / (1 - start)).clamp(0.0, 1.0);
                return Transform.scale(scale: Curves.elasticOut.transform(local), child: child);
              },
              child: AchievementBadge(icon: icon, unlocked: true, size: 48),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'ACHIEVEMENT UNLOCKED',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                      color: _gold.first,
                    ),
                  ),
                  Text(
                    title,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white),
                  ),
                  Text(
                    description,
                    style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.8)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

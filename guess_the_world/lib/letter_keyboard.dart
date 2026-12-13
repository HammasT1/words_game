import 'package:flutter/material.dart';
import 'app_theme.dart';

/// An A-Z keyboard. Used letters are disabled and turn green when they are in
/// the word, or red when they are not.
class LetterKeyboard extends StatelessWidget {
  const LetterKeyboard({
    super.key,
    required this.word,
    required this.usedLetters,
    required this.onLetter,
  });

  final String word;
  final Set<String> usedLetters;
  final ValueChanged<String> onLetter;

  static const _rows = ['ABCDEFG', 'HIJKLMN', 'OPQRSTU', 'VWXYZ'];

  @override
  Widget build(BuildContext context) {
    final colors = GameColors.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final row in _rows)
            Row(
              children: [
                // Centers the shorter last row under the others.
                if (row.length < 7) const Spacer(),
                for (final letter in row.split('')) Expanded(child: _buildKey(letter, colors)),
                if (row.length < 7) const Spacer(),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildKey(String letter, GameColors colors) {
    return Padding(
      padding: const EdgeInsets.all(3),
      child: ElevatedButton(
        key: ValueKey('key-$letter'),
        onPressed: usedLetters.contains(letter) ? null : () => onLetter(letter),
        style: ElevatedButton.styleFrom(
          backgroundColor: colors.key,
          foregroundColor: colors.keyText,
          disabledBackgroundColor: word.contains(letter) ? AppColors.correct : AppColors.wrong,
          disabledForegroundColor: Colors.white,
          elevation: 2,
          shadowColor: AppColors.indigo.withValues(alpha: 0.25),
          minimumSize: const Size(0, 46),
          padding: EdgeInsets.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: Text(letter, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
      ),
    );
  }
}

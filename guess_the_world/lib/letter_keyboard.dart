import 'package:flutter/material.dart';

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
    final dark = Theme.of(context).brightness == Brightness.dark;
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
                for (final letter in row.split('')) Expanded(child: _buildKey(letter, dark)),
                if (row.length < 7) const Spacer(),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildKey(String letter, bool dark) {
    return Padding(
      padding: const EdgeInsets.all(3),
      child: ElevatedButton(
        key: ValueKey('key-$letter'),
        onPressed: usedLetters.contains(letter) ? null : () => onLetter(letter),
        style: ElevatedButton.styleFrom(
          backgroundColor: dark ? Colors.blueGrey[700] : Colors.white,
          foregroundColor: dark ? Colors.white : Colors.blue[900],
          disabledBackgroundColor: word.contains(letter) ? Colors.green[700] : Colors.red[700],
          disabledForegroundColor: Colors.white,
          minimumSize: const Size(0, 44),
          padding: EdgeInsets.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: Text(letter, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      ),
    );
  }
}

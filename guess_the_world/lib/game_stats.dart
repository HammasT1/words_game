import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'difficulty.dart';

/// Games played and won at one difficulty.
@immutable
class DifficultyRecord {
  const DifficultyRecord({this.played = 0, this.won = 0});

  final int played;
  final int won;

  Map<String, int> toJson() => {'played': played, 'won': won};

  static DifficultyRecord fromJson(Object? json) {
    if (json is! Map) return const DifficultyRecord();
    int read(String key) => json[key] is int ? json[key] as int : 0;
    return DifficultyRecord(played: read('played'), won: read('won'));
  }
}

/// The player's results over all their games, kept between app launches.
class GameStats extends ChangeNotifier {
  /// Starts empty. With [prefs], loads what is saved there and saves every change.
  GameStats({SharedPreferences? prefs}) : _prefs = prefs {
    final saved = prefs?.getString(_key);
    if (saved != null) _read(saved);
  }

  /// Opens the stats saved on this device.
  static Future<GameStats> load() async =>
      GameStats(prefs: await SharedPreferences.getInstance());

  static const _key = 'game_stats';

  final SharedPreferences? _prefs;
  final Map<Difficulty, DifficultyRecord> _records = {};
  int _currentStreak = 0;
  int _bestStreak = 0;
  int _flawlessWins = 0;
  int _noHintWins = 0;

  DifficultyRecord recordFor(Difficulty difficulty) =>
      _records[difficulty] ?? const DifficultyRecord();

  int get played => _records.values.fold(0, (sum, r) => sum + r.played);
  int get won => _records.values.fold(0, (sum, r) => sum + r.won);

  /// The share of games won, from 0 to 100.
  int get winRate => played == 0 ? 0 : (won * 100 / played).round();

  /// Wins in a row up to the last game.
  int get currentStreak => _currentStreak;
  int get bestStreak => _bestStreak;

  /// Wins without a single wrong guess.
  int get flawlessWins => _flawlessWins;

  /// Wins without using a hint.
  int get noHintWins => _noHintWins;

  /// Records a finished round, with how many wrong guesses and hints it took.
  void recordGame(
    Difficulty difficulty, {
    required bool won,
    int mistakes = 0,
    int hintsUsed = 0,
  }) {
    final old = recordFor(difficulty);
    _records[difficulty] = DifficultyRecord(
      played: old.played + 1,
      won: old.won + (won ? 1 : 0),
    );
    _currentStreak = won ? _currentStreak + 1 : 0;
    if (_currentStreak > _bestStreak) _bestStreak = _currentStreak;
    if (won && mistakes == 0) _flawlessWins++;
    if (won && hintsUsed == 0) _noHintWins++;
    _changed();
  }

  void reset() {
    _records.clear();
    _currentStreak = 0;
    _bestStreak = 0;
    _flawlessWins = 0;
    _noHintWins = 0;
    _changed();
  }

  void _changed() {
    notifyListeners();
    _prefs?.setString(_key, jsonEncode(_toJson())).ignore();
  }

  Map<String, Object> _toJson() => {
        'difficulties': {
          for (final entry in _records.entries) entry.key.name: entry.value.toJson(),
        },
        'currentStreak': _currentStreak,
        'bestStreak': _bestStreak,
        'flawlessWins': _flawlessWins,
        'noHintWins': _noHintWins,
      };

  void _read(String saved) {
    try {
      final json = jsonDecode(saved) as Map<String, dynamic>;
      final difficulties = json['difficulties'] as Map<String, dynamic>? ?? {};
      for (final difficulty in Difficulty.values) {
        if (difficulties.containsKey(difficulty.name)) {
          _records[difficulty] = DifficultyRecord.fromJson(difficulties[difficulty.name]);
        }
      }
      _currentStreak = json['currentStreak'] as int? ?? 0;
      _bestStreak = json['bestStreak'] as int? ?? 0;
      _flawlessWins = json['flawlessWins'] as int? ?? 0;
      _noHintWins = json['noHintWins'] as int? ?? 0;
    } catch (error) {
      // Damaged saved stats must not stop the game from opening.
      debugPrint('Could not read saved stats: $error');
    }
  }
}

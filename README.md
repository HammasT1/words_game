<p align="center">
  <img src="docs/banner.svg" alt="Guess the Word: pick a letter, find the word, don't run out of guesses" width="100%">
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.47-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter 3.47">
  <img src="https://img.shields.io/badge/Dart-3.13-0175C2?style=for-the-badge&logo=dart&logoColor=white" alt="Dart 3.13">
  <img src="https://img.shields.io/badge/Android-ready-3DDC84?style=for-the-badge&logo=android&logoColor=white" alt="Android">
</p>

<p align="center">
  A colourful word-guessing game built with Flutter.<br>
  <b>6 categories · 3 difficulty levels · 119 words</b>
</p>

<p align="center">
  <a href="#-how-to-play">How to play</a> ·
  <a href="#-features">Features</a> ·
  <a href="#-run-it">Run it</a> ·
  <a href="#-add-your-own-words">Add words</a> ·
  <a href="#-whats-next">What's next</a>
</p>

<br>

<img src="docs/demo.svg" alt="Animated demo: the word TIGER is guessed one letter at a time, with one wrong guess, ending in a win with confetti" width="270" align="right">

## 🎮 How to play

1. **Choose** a category and a difficulty.
2. **Tap** a letter on the keyboard.
   - 🟩 Green: it's in the word, and every copy is revealed.
   - 🟥 Red: it isn't, and you lose an attempt.
3. **Stuck?** Tap **Hint** to reveal a letter.
4. **Fill in the word** before your attempts run out.

### Difficulty

| Level | Word length | Attempts |
|:--|:-:|:-:|
| 🌱 Easy | 4–5 letters | 6 |
| 🔥 Medium | 6 letters | 4 |
| 💀 Hard | 7–8 letters | 3 |

### Categories

🐯 Animals · 🌍 Countries · 🍕 Food<br>
🥭 Fruits · 🏏 Sports · 🚀 Vehicles

<br clear="right">

## ✨ Features

| Feature | What it does |
|:--|:--|
| ⌨️ **A–Z keyboard** | One tap per guess, and used letters can't be tapped twice |
| 🎉 **Confetti** | A burst of colour for every win |
| 📳 **Shake and vibration** | You feel a wrong guess as well as see it |
| 🔊 **Sound effects** | Correct, wrong, win and lose, with a mute button |
| 🌙 **Dark mode** | Follows your phone, or switch it yourself |
| ♿ **Reduced motion** | Confetti and shake stay off if your phone has animations turned off |

## 🚀 Run it

You need [Flutter](https://docs.flutter.dev/get-started/install) 3.47 or newer and an Android emulator or phone.

```bash
git clone https://github.com/HammasT1/words_game.git
cd words_game/guess_the_world
flutter pub get
flutter run
```

Run the tests with `flutter test`.

## 🧩 Add your own words

Open [`word_categories.dart`](guess_the_world/lib/word_categories.dart) and add to a list, or create a new category:

```dart
'Space': [
  'MOON', 'COMET',       // easy: 4–5 letters
  'PLANET', 'GALAXY',    // medium: 6 letters
  'ECLIPSE', 'ASTEROID', // hard: 7–8 letters
  // ...
],
```

Use 4–8 capital letters with no spaces. Every category needs at least 6 words for each difficulty level; `flutter test` checks this for you.

<details>
<summary><b>📁 Project structure</b></summary>

<br>

```text
guess_the_world/
├── assets/sounds/            Sound effects
├── lib/
│   ├── main.dart             App start and themes
│   ├── game_screen.dart      The game screen
│   ├── word_manager.dart     Word picking, guesses and hints
│   ├── word_categories.dart  The word lists
│   ├── difficulty.dart       Word lengths and attempts per level
│   ├── letter_keyboard.dart  The A–Z keyboard
│   ├── game_sounds.dart      Sound playback
│   └── confetti.dart         The win animation
└── test/                     Game tests
```

</details>

## 🔭 What's next

- [x] Word categories
- [x] On-screen keyboard
- [x] Difficulty levels
- [x] Sounds, confetti and dark mode
- [ ] Score, win streak and limited hints
- [ ] Saved progress

---

<p align="center">
  Made with 💙 by <a href="https://github.com/HammasT1">Muhammad Hammas Rasheed</a>
</p>

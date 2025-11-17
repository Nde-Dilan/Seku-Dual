# Seku Dual 🎮

An offline two-player quiz game built with Flutter, featuring head-to-head gameplay in portrait mode.

## Features ✨

- **Dual-Player Gameplay**: Two players compete simultaneously on the same device
- **Rotated UI**: Player A's UI is rotated 180° for face-to-face play
- **Offline Mode**: Fully functional without internet after initial setup
- **CSV Import**: Import your own question banks from CSV files
- **OpenTDB Integration**: Download trivia questions from the Open Trivia Database
- **Dark Theme**: Eye-friendly dark mode interface
- **True/False Questions**: Simple and fast gameplay mechanics

## Getting Started 🚀

### Prerequisites

- Flutter SDK (3.5.4 or higher)
- Dart SDK (^3.5.4)

### Installation

1. Clone this repository:

```bash
git clone https://github.com/Nde-Dilan/seku_dual.git
cd seku_dual
```

2. Install dependencies:

```bash
flutter pub get
```

3. Run the app:

```bash
flutter run
```

## Usage 📱

### Home Screen (Question Banks)

1. **Import CSV**: Tap "Import CSV" to select a CSV file from your device
2. **Download from OpenTDB**: Tap "Download" to fetch questions from OpenTDB
3. **Start Game**: Tap on any question bank to start playing
4. **Delete Bank**: Long-press on a bank card to delete it

### CSV Format

Your CSV files must follow this structure:

```csv
question,correct,wrong1,wrong2,wrong3,category,difficulty
The Earth is flat,False,True,Maybe,Sometimes,Science,easy
Water boils at 100°C,True,False,Sometimes,Never,Science,easy
```

**Columns:**

- `question`: The question text or statement
- `correct`: The correct answer
- `wrong1`, `wrong2`, `wrong3`: Three incorrect answers
- `category`: Question category (e.g., "Science", "Geography")
- `difficulty`: Difficulty level (e.g., "easy", "medium", "hard")

### Gameplay

1. Each player faces their side of the device
2. A statement appears in the center
3. Players decide if the statement is TRUE or FALSE
4. Tap the ✓ (TRUE) or ✗ (FALSE) button
5. Both players must answer before moving to the next question
6. Score is tracked throughout the game
7. Winner is announced at the end!

**Default Settings:**

- 10 questions per game
- Questions are shuffled randomly
- Statements can be either correct or incorrect (50/50)

## Project Structure 📁

```
lib/
├── main.dart                    # App entry point
├── models/
│   ├── question.dart           # Question data model
│   └── question_bank.dart      # QuestionBank container
├── pages/
│   ├── question_banks_page.dart # Home screen
│   └── game_page.dart          # Gameplay screen
└── services/
    ├── csv_service.dart        # CSV parsing/generation
    ├── storage_service.dart    # Local file I/O
    └── opentdb_service.dart    # OpenTDB API integration
```

## Testing 🧪

Run tests:

```bash
flutter test
```

Run analysis:

```bash
flutter analyze
```

## Building 🏗️

### Android

```bash
flutter build apk --release
```

### For Google Play

```bash
flutter build appbundle
```

## Sample Questions 📝

A sample question bank is included in `assets/sample_questions.csv` with 20 questions covering various topics like Science, Geography, Math, and more.

## Performance Tips ⚡

- Keep question banks between 50-100 questions for optimal performance
- Files with >500 questions will show a warning
- Split large question banks into smaller themed banks

## OpenTDB Attribution 🌐

This app uses the [Open Trivia Database](https://opentdb.com/) for downloading questions.

- All questions are in the public domain
- No account or API key required
- Respectful rate limiting is built-in

## Contributing 🤝

Contributions are welcome! Please feel free to submit a Pull Request.

## License 📄

This project is open source and available under the [MIT License](LICENSE).(Coming.... )

## Troubleshooting 🔧

### CSV Import Fails

- Ensure your CSV has exactly 7 columns
- Check that the header row matches the expected format
- Remove any special characters or formatting

### OpenTDB Download Fails

- Check your internet connection
- Try reducing the number of questions requested
- Verify you haven't exceeded API rate limits

### App Crashes on Startup

- Clear app data and restart
- Ensure all dependencies are installed: `flutter pub get`
- Check Flutter version: `flutter --version`

## Roadmap 🗺️

Future enhancements:

- [ ] Multiple choice questions support
- [ ] Game settings (timer, question count)
- [ ] Export question banks
- [ ] Statistics and leaderboards
- [ ] Sound effects and animations
- [ ] Custom themes

## Contact 📧

For questions or support, please open an issue on GitHub.

---

Made with ❤️ using Flutter

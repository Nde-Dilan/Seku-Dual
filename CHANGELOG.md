# Changelog

All notable changes to this project will be documented in this file.

## [1.0.0] - 2025-01-15

### Added

- Initial release of Seku Dual
- Two-player quiz gameplay with split-screen layout
- Player A UI rotation (180°) for face-to-face play
- CSV import functionality for custom question banks
- OpenTDB integration for downloading trivia questions
- Dark theme with Material 3 design
- Portrait-only orientation lock
- Question bank management (list, search, delete)
- True/False question mechanics
- Score tracking for both players
- Game over screen with winner announcement
- Sample question bank with 20 questions
- Comprehensive error handling and validation
- CSV validation with user-friendly error messages
- File size warnings for large question banks (>500 questions)

### Features

- **Question Bank Management**: Import, download, and organize question banks
- **Dual-Player Gameplay**: Simultaneous answering with independent score tracking
- **CSV Support**: Standard 7-column format (question, correct, wrong1-3, category, difficulty)
- **OpenTDB Integration**: Download questions by category and difficulty
- **Offline Support**: Full functionality without internet after initial setup

### Technical

- Flutter 3.5.4+ with Dart 3.5.4+
- Dependencies:
  - path_provider: ^2.1.0
  - csv: ^6.0.0
  - http: ^1.2.0
  - file_picker: ^6.0.0
- Clean architecture with models, services, and pages separation
- Comprehensive unit tests
- Lint-free codebase (flutter analyze passes)

### Known Limitations

- True/False questions only (multiple choice planned for future)
- No game timer (future enhancement)
- No export functionality yet
- Limited to 10 questions per game (configurable in future)

## Future Roadmap

### [1.1.0] - Planned

- Multiple choice question support
- Game settings page (timer, question count, difficulty filter)
- Export question banks to CSV
- Statistics and game history

### [1.2.0] - Planned

- Sound effects and animations
- Custom themes (light mode option)
- Question bank categories and filtering
- Difficulty-based scoring

### [2.0.0] - Not Planned

- Leaderboards and achievements
- Question bank sharing
- Custom game modes (speed round, survival mode)
- Multiplayer over local network

# Contributing to Jellyfin Local Mirror

Thank you for your interest in contributing to Jellyfin Local Mirror! We welcome contributions from the community.

## Getting Started

1. Fork the repository
2. Clone your fork: `git clone https://github.com/YOUR_USERNAME/jellyfin_local_mirror.git`
3. Create a new branch: `git checkout -b feature/your-feature-name`
4. Make your changes
5. Test your changes
6. Commit your changes: `git commit -m "Add some feature"`
7. Push to your fork: `git push origin feature/your-feature-name`
8. Open a Pull Request

## Development Setup

### Prerequisites
- Flutter SDK (>=3.38.0)
- Dart SDK (>=3.9.0)
- Android Studio / VS Code with Flutter extensions

### Installation
```bash
# Install dependencies
flutter pub get

# Run code generation (if needed)
flutter pub run build_runner build --delete-conflicting-outputs

# Run the app
flutter run
```

## Code Style

This project follows the official [Dart Style Guide](https://dart.dev/guides/language/effective-dart/style).

### Formatting
- Use `dart format .` to format your code
- Run `flutter analyze` to check for issues

### Naming Conventions
- Use `UpperCamelCase` for classes, enums, and typedef names
- Use `lowerCamelCase` for variable, method, and function names
- Use `lowercase_with_underscores` for file names
- Use single quotes for strings

### Comments
- Add comments for complex logic
- Use `///` for documentation comments
- Keep comments concise and meaningful

## Architecture

This project follows Clean Architecture principles:

```
lib/
├── core/          # Core functionality (DI, error handling, network)
├── features/      # Feature modules (auth, media, sync)
│   └── feature/
│       ├── data/         # Repository implementations, data sources
│       ├── domain/       # Entities, repository interfaces, use cases
│       └── presentation/ # BLoC, pages, widgets
└── config/        # App configuration
```

### Creating a New Feature

1. Create the feature folder structure
2. Define domain entities
3. Create repository interface
4. Implement use cases
5. Create data sources and repository implementation
6. Implement presentation layer (BLoC, pages, widgets)
7. Add tests

## Testing

### Running Tests
```bash
# Run all tests
flutter test

# Run tests with coverage
flutter test --coverage

# Run specific test file
flutter test test/path/to/test_file.dart
```

### Writing Tests
- Write unit tests for domain layer (entities, use cases)
- Write widget tests for presentation layer
- Use `mocktail` for mocking dependencies
- Use `bloc_test` for testing BLoCs

Example test structure:
```dart
void main() {
  group('FeatureName', () {
    test('should do something', () {
      // Arrange
      
      // Act
      
      // Assert
    });
  });
}
```

## Pull Request Guidelines

### Before Submitting
- [ ] Code follows the project's style guidelines
- [ ] Code has been formatted (`dart format .`)
- [ ] No analyzer warnings (`flutter analyze`)
- [ ] Tests have been added/updated
- [ ] All tests pass
- [ ] Documentation has been updated (if needed)
- [ ] Commit messages are clear and descriptive

### PR Description
Include:
- What changes were made
- Why the changes were made
- Any breaking changes
- Screenshots (for UI changes)
- Related issues

## Issue Reporting

When reporting issues, please include:
- Flutter version (`flutter --version`)
- Platform (Android, iOS, Linux, Windows, macOS)
- Steps to reproduce
- Expected behavior
- Actual behavior
- Screenshots (if applicable)
- Error logs

## Code of Conduct

- Be respectful and inclusive
- Welcome newcomers
- Focus on constructive criticism
- Help others learn and grow

## Questions?

If you have questions:
- Open an issue with the "question" label
- Reach out to the maintainers

Thank you for contributing! 🎉

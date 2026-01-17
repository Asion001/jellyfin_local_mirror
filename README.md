# Jellyfin Local Mirror

A Flutter application that allows you to sync media from your remote Jellyfin server to local disk (selected episodes, seasons, and movies) and start a local Jellyfin server for offline viewing.

## Features

- 🔐 **Secure Authentication**: Connect to your Jellyfin server with username/password
- 📺 **Media Browsing**: Browse movies, TV shows, seasons, and episodes
- 💾 **Selective Sync**: Choose specific media items to download locally
- 📥 **Download Management**: Monitor and control download progress
- 🗄️ **Local Storage**: Store media files for offline access
- 🎬 **Local Jellyfin Server**: Server lifecycle scaffold (content serving in progress)
- 🔄 **Sync Status**: (Planned) Sync watched state back to remote server

## Architecture

This project follows **Clean Architecture** principles with clear separation of concerns:

```
lib/
├── core/              # Core functionality
│   ├── di/           # Dependency injection
│   ├── error/        # Error handling
│   ├── network/      # Network layer
│   └── utils/        # Utilities
├── features/         # Feature modules
│   ├── auth/         # Authentication
│   ├── media/        # Media browsing
│   ├── sync/         # Download/sync
│   └── local_server/ # Local server management
└── config/           # App configuration
```

Each feature follows a layered structure:

- **Domain Layer**: Entities, Repository interfaces, Use cases
- **Data Layer**: Repository implementations, Data sources, Models
- **Presentation Layer**: BLoC/State management, Pages, Widgets

## Technology Stack

- **Flutter**: Cross-platform UI framework
- **Get It + Injectable**: Dependency injection
- **Dio + Retrofit**: HTTP client + API layer
- **Hive/SQLite**: Local data persistence
- **AutoRoute**: Navigation
- **Dartz**: Functional programming utilities
- **flutter_bloc**: State management (planned)

## Getting Started

### Prerequisites

- Flutter SDK (>=3.38.0)
- Dart SDK (>=3.9.0)
- Android Studio / VS Code with Flutter extensions
- A Jellyfin server instance

### Installation

1. Clone the repository:

```bash
git clone https://github.com/Asion001/jellyfin_local_mirror.git
cd jellyfin_local_mirror
```

2. Install dependencies:

```bash
flutter pub get
```

3. Run code generation (when needed):

```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

4. Run the app:

```bash
# For development
flutter run

# For specific platform
flutter run -d linux
flutter run -d android
flutter run -d windows
```

## Development

### Code Generation

This project uses code generation for:

- JSON serialization (`json_serializable`)
- Dependency injection (`injectable`)
- Immutable models (`freezed`)

Run generation after making changes to annotated classes:

```bash
flutter pub run build_runner watch
```

### Testing

Run all tests:

```bash
flutter test
```

Run tests with coverage:

```bash
flutter test --coverage
```

### Linting

Check code quality:

```bash
flutter analyze
```

Format code:

```bash
dart format .
```

## Building

### Android

```bash
flutter build apk --release
# or
flutter build appbundle --release
```

### iOS

```bash
flutter build ios --release
```

### Linux

```bash
flutter build linux --release
```

### Windows

```bash
flutter build windows --release
```

### macOS

```bash
flutter build macos --release
```

## Project Structure

### Core Modules

- **Error Handling**: Custom failures and exceptions for error management
- **Network Layer**: Configured Dio client with interceptors
- **Dependency Injection**: Injectable setup with GetIt

### Features

#### Authentication

- Connect to Jellyfin servers
- User authentication
- Session management

#### Media Browsing

- Browse movies and TV shows
- View seasons and episodes
- Search functionality
- View local media library

#### Sync/Download

- Queue media for download
- Monitor download progress
- Pause/resume/cancel downloads
- Manage local storage

#### Local Server (Coming Soon)

- Start/stop local Jellyfin server
- Serve downloaded content
- Server status monitoring

## References

This project follows architectural patterns and best practices from:

- **Flutter Architecture**: [OpenQuester](https://github.com/OpenQuester/OpenQuester) - CI/CD and architecture reference
- **Jellyfin Dart Implementation**: [Fladder](https://github.com/DonutWare/Fladder) - Jellyfin API integration
- **Jellyfin SDK**: [jelly_dart](https://github.com/Asion001/jelly_dart) - Dart SDK for Jellyfin

## Roadmap

- [x] Initial project setup
- [x] Clean architecture structure
- [x] Basic UI implementation
- [x] Jellyfin API integration
- [x] Authentication flow (remote integration)
- [x] Media browsing functionality
- [x] Download/sync implementation (core flow)
- [x] Local storage management
- [ ] Local Jellyfin server integration (content serving)
- [ ] Watched state sync
- [ ] State management (BLoC wiring)
- [ ] Settings and configuration
- [ ] Offline mode enhancements

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## License

This project is open source and available under the [MIT License](LICENSE).

## Acknowledgments

- Jellyfin Team for the excellent media server
- Flutter Team for the amazing framework
- OpenQuester for architecture inspiration
- Fladder for Jellyfin integration examples

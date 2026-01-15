# Quick Start Guide

Get up and running with Jellyfin Local Mirror in minutes!

## Prerequisites

- Flutter SDK 3.38.0 or higher
- Dart SDK 3.9.0 or higher
- A Jellyfin server (remote or local)
- Android Studio, VS Code, or your preferred IDE

## Installation

### 1. Clone the Repository

```bash
git clone https://github.com/Asion001/jellyfin_local_mirror.git
cd jellyfin_local_mirror
```

### 2. Install Dependencies

```bash
flutter pub get
```

### 3. Run Code Generation (Optional for now)

```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

Note: This step will be required once data layer implementations are added.

### 4. Run the App

```bash
# List available devices
flutter devices

# Run on default device
flutter run

# Run on specific device
flutter run -d <device-id>
```

## First Launch

### Connecting to Your Jellyfin Server

1. **Launch the app** - You'll see the login screen
2. **Enter your server URL** - For example: `https://jellyfin.example.com`
3. **Enter your username** - Your Jellyfin username
4. **Enter your password** - Your Jellyfin password
5. **Click Connect** - The app will authenticate with your server

### Browsing Media

Once connected, you'll see three tabs:
- **Movies**: Browse all available movies
- **TV Shows**: Browse TV series, seasons, and episodes
- **Local**: View your downloaded media

### Downloading Media

1. Browse to a movie or TV show
2. Tap the download icon
3. The item will be added to the download queue
4. Tap the **Downloads** FAB to see progress

### Managing Downloads

In the Downloads screen you can:
- **Pause** active downloads
- **Resume** paused downloads
- **Cancel** unwanted downloads
- **View progress** of all downloads

## Platform-Specific Setup

### Android

No additional setup required. Just run `flutter run`.

### iOS

1. Open `ios/Runner.xcworkspace` in Xcode
2. Select your development team
3. Run from Xcode or use `flutter run`

### Linux

```bash
# Install dependencies
sudo apt-get install clang cmake ninja-build pkg-config libgtk-3-dev

# Enable Linux desktop
flutter config --enable-linux-desktop

# Run
flutter run -d linux
```

### Windows

```bash
# Enable Windows desktop
flutter config --enable-windows-desktop

# Run
flutter run -d windows
```

### macOS

```bash
# Enable macOS desktop
flutter config --enable-macos-desktop

# Run
flutter run -d macos
```

## Configuration

### Server Settings

Currently configured through the login screen. Future versions will include:
- Saving multiple server connections
- Default download location
- Download quality settings
- Sync preferences

## Troubleshooting

### Can't Connect to Server

- Verify the server URL is correct
- Check if the server is accessible from your network
- Ensure your username and password are correct
- Check if HTTPS certificate is valid (for remote servers)

### Build Errors

```bash
# Clean and rebuild
flutter clean
flutter pub get
flutter pub run build_runner clean
flutter pub run build_runner build --delete-conflicting-outputs
```

### Platform-Specific Issues

**Android:**
- Check minimum SDK version (API 21+)
- Verify internet permissions in AndroidManifest.xml

**iOS:**
- Check deployment target (iOS 11.0+)
- Verify signing configuration

**Desktop:**
- Ensure platform is enabled: `flutter config --enable-<platform>-desktop`
- Install platform-specific dependencies

## Next Steps

- Explore the **Media Browser** to see your content
- Try downloading some media
- Check out the [Development Guide](docs/DEVELOPMENT.md) to contribute
- Read the [Architecture Documentation](docs/ARCHITECTURE.md) to understand the codebase

## Getting Help

- **Issues**: Open an issue on [GitHub](https://github.com/Asion001/jellyfin_local_mirror/issues)
- **Discussions**: Join discussions on GitHub
- **Documentation**: Check the [docs](docs/) folder

## What's Working

✅ Project structure and architecture  
✅ Basic UI implementation  
✅ Navigation between screens  
✅ Theme support (light/dark)  

## What's Coming

🚧 Jellyfin API integration  
🚧 Authentication flow  
🚧 Real media browsing  
🚧 Download functionality  
🚧 Local storage  
🚧 Local server integration  

## Development Mode

For development, you may want to enable additional debugging:

```dart
// In main.dart, you can enable additional logging
void main() async {
  // Enable more verbose logging
  Logger.root.level = Level.ALL;
  
  // Rest of initialization...
}
```

Happy coding! 🎉

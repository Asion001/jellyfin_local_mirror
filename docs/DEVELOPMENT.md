# Development Guide

## Project Overview

Jellyfin Local Mirror is a cross-platform Flutter application that enables users to:
- Connect to a remote Jellyfin server
- Browse and select media (movies, TV shows, episodes)
- Download selected media to local storage
- Run a local Jellyfin server to serve downloaded content
- Sync watched status back to the remote server (future feature)

## Development Workflow

### 1. Setting Up Development Environment

```bash
# Clone the repository
git clone https://github.com/Asion001/jellyfin_local_mirror.git
cd jellyfin_local_mirror

# Install dependencies
flutter pub get

# Verify setup
flutter doctor
```

### 2. Running the App

```bash
# Run on connected device
flutter run

# Run on specific device
flutter devices  # List available devices
flutter run -d <device_id>

# Run with hot reload (development)
flutter run --debug

# Run in release mode
flutter run --release
```

### 3. Code Generation

The project uses code generation for:
- Dependency injection (injectable)
- JSON serialization (json_serializable)
- Immutable models (freezed)

```bash
# One-time generation
flutter pub run build_runner build --delete-conflicting-outputs

# Watch mode (regenerates on file changes)
flutter pub run build_runner watch --delete-conflicting-outputs

# Clean generated files
flutter pub run build_runner clean
```

### 4. Testing

```bash
# Run all tests
flutter test

# Run with coverage
flutter test --coverage

# Run specific test
flutter test test/path/to/test.dart

# Generate coverage report (requires lcov)
genhtml coverage/lcov.info -o coverage/html
open coverage/html/index.html
```

### 5. Code Quality

```bash
# Format code
dart format .

# Analyze code
flutter analyze

# Fix common issues
dart fix --apply
```

## Project Structure Explained

```
lib/
├── main.dart                    # App entry point
├── core/                        # Core functionality
│   ├── di/                      # Dependency injection setup
│   │   ├── injection.dart       # DI configuration
│   │   └── injection.config.dart # Generated DI code
│   ├── error/                   # Error handling
│   │   ├── exceptions.dart      # Exception classes
│   │   └── failures.dart        # Failure classes
│   ├── network/                 # Network layer
│   │   ├── network_client.dart  # Dio configuration
│   │   └── network_info.dart    # Connectivity checking
│   └── utils/                   # Utilities
│       └── usecase.dart         # Base use case class
├── features/                    # Feature modules
│   ├── auth/                    # Authentication feature
│   │   ├── data/
│   │   │   ├── datasources/     # Remote/local data sources
│   │   │   ├── models/          # Data models (DTOs)
│   │   │   └── repositories/    # Repository implementations
│   │   ├── domain/
│   │   │   ├── entities/        # Business entities
│   │   │   ├── repositories/    # Repository interfaces
│   │   │   └── usecases/        # Use cases
│   │   └── presentation/
│   │       ├── bloc/            # State management
│   │       ├── pages/           # Screen widgets
│   │       └── widgets/         # Reusable widgets
│   ├── media/                   # Media browsing feature
│   ├── sync/                    # Download/sync feature
│   └── local_server/            # Local server feature
└── config/                      # App configuration
    ├── app_router.dart          # Route configuration
    └── theme.dart               # Theme configuration
```

## Adding a New Feature

### Step 1: Create Feature Structure

```bash
mkdir -p lib/features/new_feature/{data/{datasources,models,repositories},domain/{entities,repositories,usecases},presentation/{bloc,pages,widgets}}
```

### Step 2: Define Domain Layer

```dart
// 1. Create entity (lib/features/new_feature/domain/entities/item.dart)
class Item extends Equatable {
  final String id;
  final String name;
  
  const Item({required this.id, required this.name});
  
  @override
  List<Object?> get props => [id, name];
}

// 2. Create repository interface (lib/features/new_feature/domain/repositories/item_repository.dart)
abstract class ItemRepository {
  Future<Either<Failure, List<Item>>> getItems();
}

// 3. Create use case (lib/features/new_feature/domain/usecases/get_items.dart)
@injectable
class GetItemsUseCase implements UseCase<List<Item>, NoParams> {
  final ItemRepository repository;
  
  GetItemsUseCase(this.repository);
  
  @override
  Future<Either<Failure, List<Item>>> call(NoParams params) {
    return repository.getItems();
  }
}
```

### Step 3: Implement Data Layer

```dart
// 1. Create model (lib/features/new_feature/data/models/item_model.dart)
@JsonSerializable()
class ItemModel extends Item {
  const ItemModel({required super.id, required super.name});
  
  factory ItemModel.fromJson(Map<String, dynamic> json) => _$ItemModelFromJson(json);
  Map<String, dynamic> toJson() => _$ItemModelToJson(this);
}

// 2. Create data source (lib/features/new_feature/data/datasources/item_remote_data_source.dart)
@injectable
class ItemRemoteDataSource {
  final NetworkClient client;
  
  ItemRemoteDataSource(this.client);
  
  Future<List<ItemModel>> getItems() async {
    // Implementation
  }
}

// 3. Implement repository (lib/features/new_feature/data/repositories/item_repository_impl.dart)
@LazySingleton(as: ItemRepository)
class ItemRepositoryImpl implements ItemRepository {
  final ItemRemoteDataSource remoteDataSource;
  
  ItemRepositoryImpl(this.remoteDataSource);
  
  @override
  Future<Either<Failure, List<Item>>> getItems() async {
    try {
      final items = await remoteDataSource.getItems();
      return Right(items);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
```

### Step 4: Create Presentation Layer

```dart
// 1. Create BLoC events and states
// 2. Implement BLoC
// 3. Create page widget
// 4. Connect to routing
```

### Step 5: Run Code Generation

```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

### Step 6: Add Tests

```dart
// test/features/new_feature/domain/usecases/get_items_test.dart
void main() {
  late GetItemsUseCase useCase;
  late MockItemRepository mockRepository;
  
  setUp(() {
    mockRepository = MockItemRepository();
    useCase = GetItemsUseCase(mockRepository);
  });
  
  test('should get items from repository', () async {
    // Arrange
    final items = [Item(id: '1', name: 'Test')];
    when(() => mockRepository.getItems())
        .thenAnswer((_) async => Right(items));
    
    // Act
    final result = await useCase(NoParams());
    
    // Assert
    expect(result, Right(items));
    verify(() => mockRepository.getItems()).called(1);
  });
}
```

## Debugging

### VS Code
Add to `.vscode/launch.json`:
```json
{
  "version": "0.2.0",
  "configurations": [
    {
      "name": "Flutter",
      "type": "dart",
      "request": "launch",
      "program": "lib/main.dart"
    }
  ]
}
```

### Android Studio
1. Open Run > Edit Configurations
2. Click + > Flutter
3. Set entry point to `lib/main.dart`

## Common Tasks

### Update Dependencies
```bash
flutter pub upgrade
```

### Clear Build Cache
```bash
flutter clean
flutter pub get
```

### Build for Production
```bash
# Android
flutter build apk --release
flutter build appbundle --release

# iOS
flutter build ios --release

# Linux
flutter build linux --release

# Windows
flutter build windows --release
```

## Resources

- [Flutter Documentation](https://docs.flutter.dev/)
- [Dart Documentation](https://dart.dev/guides)
- [Clean Architecture Guide](https://resocoder.com/flutter-clean-architecture-tdd/)
- [BLoC Documentation](https://bloclibrary.dev/)
- [Jellyfin API Documentation](https://api.jellyfin.org/)

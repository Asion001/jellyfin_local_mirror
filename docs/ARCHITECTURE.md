# Architecture Documentation

## Overview

Jellyfin Local Mirror follows the **Clean Architecture** pattern as popularized by Robert C. Martin (Uncle Bob). This architecture promotes separation of concerns, testability, and maintainability.

## Architecture Layers

### 1. Domain Layer (Business Logic)

The innermost layer that contains business entities and use cases. This layer is:
- Independent of any framework or external agency
- Pure Dart (no Flutter dependencies)
- Contains the core business rules

**Components:**
- **Entities**: Business objects (e.g., `MediaItem`, `User`, `SyncTask`)
- **Repository Interfaces**: Abstract contracts for data access
- **Use Cases**: Single-responsibility business logic operations

### 2. Data Layer (Data Management)

This layer implements the repository interfaces defined in the domain layer and manages data from various sources.

**Components:**
- **Repository Implementations**: Concrete implementations of domain repositories
- **Data Sources**: Remote (API) and Local (Database/Cache) data sources
- **Models**: Data transfer objects (DTOs) for serialization

### 3. Presentation Layer (UI)

The outermost layer that handles user interface and user interactions.

**Components:**
- **BLoC/Cubit**: State management
- **Pages**: Full-screen views
- **Widgets**: Reusable UI components

## Best Practices

1. **Single Responsibility**: Each class has one reason to change
2. **Dependency Inversion**: Depend on abstractions, not concretions
3. **Open/Closed Principle**: Open for extension, closed for modification
4. **Testability**: All layers are independently testable
5. **Immutability**: Use immutable entities and states
6. **Type Safety**: Leverage Dart's type system

## References

- [Clean Architecture by Robert C. Martin](https://blog.cleancoder.com/uncle-bob/2012/08/13/the-clean-architecture.html)
- [OpenQuester Architecture](https://github.com/OpenQuester/OpenQuester)

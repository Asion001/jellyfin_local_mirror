import 'package:flutter_test/flutter_test.dart';
import 'package:jellyfin_local_mirror/features/auth/domain/entities/user.dart';

void main() {
  group('User Entity Tests', () {
    test('User should be created with correct properties', () {
      // Arrange
      const user = User(
        id: '123',
        name: 'Test User',
        serverId: 'server-1',
        hasPassword: true,
      );

      // Assert
      expect(user.id, '123');
      expect(user.name, 'Test User');
      expect(user.serverId, 'server-1');
      expect(user.hasPassword, true);
    });

    test('User copyWith should create a new instance with updated values', () {
      // Arrange
      const user = User(
        id: '123',
        name: 'Test User',
      );

      // Act
      final updatedUser = user.copyWith(name: 'Updated User');

      // Assert
      expect(updatedUser.id, '123');
      expect(updatedUser.name, 'Updated User');
      expect(user.name, 'Test User'); // Original should be unchanged
    });

    test('Two users with same properties should be equal', () {
      // Arrange
      const user1 = User(id: '123', name: 'Test User');
      const user2 = User(id: '123', name: 'Test User');

      // Assert
      expect(user1, user2);
      expect(user1.hashCode, user2.hashCode);
    });
  });
}

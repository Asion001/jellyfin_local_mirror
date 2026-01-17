import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:jellyfin_local_mirror/config/app_router.gr.dart';
import 'package:jellyfin_local_mirror/core/di/injection.dart';
import 'package:jellyfin_local_mirror/core/error/failures.dart';
import 'package:jellyfin_local_mirror/features/auth/domain/entities/server_connection.dart';
import 'package:jellyfin_local_mirror/features/auth/domain/repositories/auth_repository.dart';

/// Account management page for multiple Jellyfin servers
@RoutePage()
class AccountManagementPage extends StatefulWidget {
  const AccountManagementPage({super.key});

  @override
  State<AccountManagementPage> createState() => _AccountManagementPageState();
}

class _AccountManagementPageState extends State<AccountManagementPage> {
  late final AuthRepository _authRepository = getIt<AuthRepository>();
  bool _isLoading = true;
  String? _errorMessage;
  List<ServerConnection> _connections = [];

  @override
  void initState() {
    super.initState();
    _loadConnections();
  }

  Future<void> _loadConnections() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await _authRepository.getConnections();
    if (!mounted) {
      return;
    }

    result.fold(
      (failure) {
        setState(() {
          _errorMessage = _failureMessage(failure);
          _isLoading = false;
          _connections = [];
        });
      },
      (connections) {
        setState(() {
          _connections = connections;
          _isLoading = false;
        });
      },
    );
  }

  String _failureMessage(Failure failure) {
    return failure.message.isEmpty
        ? 'Something went wrong while loading accounts.'
        : failure.message;
  }

  Future<void> _addAccount() async {
    await context.router.push(LoginRoute());
    if (!mounted) {
      return;
    }
    await _loadConnections();
  }

  Future<void> _setActive(ServerConnection connection) async {
    final result = await _authRepository.setActiveConnection(connection.id);
    if (!mounted) {
      return;
    }
    result.fold(
      (failure) => _showMessage(_failureMessage(failure)),
      (_) => _showMessage('Active account updated.'),
    );
    await _loadConnections();
  }

  Future<void> _removeConnection(
    ServerConnection connection, {
    required String actionLabel,
  }) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('$actionLabel account?'),
          content: Text(
            'This will remove ${connection.name} from this device.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(actionLabel),
            ),
          ],
        );
      },
    );

    if (confirm != true) {
      return;
    }

    final result = await _authRepository.removeConnection(connection.id);
    if (!mounted) {
      return;
    }
    result.fold(
      (failure) => _showMessage(_failureMessage(failure)),
      (_) => _showMessage('Account removed.'),
    );
    await _loadConnections();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Accounts'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _addAccount,
            tooltip: 'Add account',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
          ? _ErrorState(
              message: _errorMessage!,
              onRetry: _loadConnections,
            )
          : _connections.isEmpty
          ? _EmptyState(onAdd: _addAccount)
          : RefreshIndicator(
              onRefresh: _loadConnections,
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _connections.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final connection = _connections[index];
                  return _AccountTile(
                    connection: connection,
                    onSetActive: _setActive,
                    onRemove: (connection, label) => _removeConnection(
                      connection,
                      actionLabel: label,
                    ),
                  );
                },
              ),
            ),
    );
  }
}

class _AccountTile extends StatelessWidget {
  const _AccountTile({
    required this.connection,
    required this.onSetActive,
    required this.onRemove,
  });

  final ServerConnection connection;
  final Future<void> Function(ServerConnection connection) onSetActive;
  final Future<void> Function(ServerConnection connection, String label)
  onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isActive = connection.isActive;
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.primaryContainer,
          child: Icon(
            Icons.dns,
            color: theme.colorScheme.onPrimaryContainer,
          ),
        ),
        title: Text(connection.name),
        subtitle: Text(connection.url),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isActive)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  'Active',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
            PopupMenuButton<_AccountAction>(
              onSelected: (action) {
                switch (action) {
                  case _AccountAction.makeActive:
                    onSetActive(connection);
                    break;
                  case _AccountAction.logout:
                    onRemove(connection, 'Logout');
                    break;
                  case _AccountAction.remove:
                    onRemove(connection, 'Remove');
                    break;
                }
              },
              itemBuilder: (context) {
                final items = <PopupMenuEntry<_AccountAction>>[];
                if (!isActive) {
                  items.add(
                    const PopupMenuItem(
                      value: _AccountAction.makeActive,
                      child: Text('Make active'),
                    ),
                  );
                }
                items.add(
                  PopupMenuItem(
                    value: isActive
                        ? _AccountAction.logout
                        : _AccountAction.remove,
                    child: Text(isActive ? 'Logout' : 'Remove'),
                  ),
                );
                return items;
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.account_circle,
              size: 72,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text(
              'No accounts yet',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Add a server account to start syncing media.',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: const Text('Add account'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: Theme.of(context).textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

enum _AccountAction { makeActive, logout, remove }

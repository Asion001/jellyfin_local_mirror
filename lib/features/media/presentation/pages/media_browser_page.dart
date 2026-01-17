import 'package:auto_route/auto_route.dart';
import 'package:dartz/dartz.dart' hide State;
import 'package:flutter/material.dart';
import 'package:jellyfin_dart/jellyfin_dart.dart' hide MediaType;
import 'package:jellyfin_local_mirror/config/app_router.gr.dart';
import 'package:jellyfin_local_mirror/core/di/injection.dart';
import 'package:jellyfin_local_mirror/core/error/failures.dart';
import 'package:jellyfin_local_mirror/features/local_server/domain/entities/local_server_status.dart';
import 'package:jellyfin_local_mirror/features/local_server/domain/repositories/local_server_repository.dart';
import 'package:jellyfin_local_mirror/features/media/domain/entities/media_item.dart';
import 'package:jellyfin_local_mirror/features/media/domain/repositories/media_repository.dart';
import 'package:jellyfin_local_mirror/features/media/domain/usecases/get_media_items.dart';
import 'package:jellyfin_local_mirror/features/sync/domain/repositories/sync_repository.dart';

/// Media browser page for browsing and selecting media to sync
@RoutePage()
class MediaBrowserPage extends StatefulWidget {
  const MediaBrowserPage({super.key});

  @override
  State<MediaBrowserPage> createState() => _MediaBrowserPageState();
}

class _MediaBrowserPageState extends State<MediaBrowserPage> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Media Library'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              // TODO: Implement search
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              // TODO: Implement settings
            },
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: const [_MoviesTab(), _ShowsTab(), _LocalTab()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.movie_outlined),
            selectedIcon: Icon(Icons.movie),
            label: 'Movies',
          ),
          NavigationDestination(
            icon: Icon(Icons.tv_outlined),
            selectedIcon: Icon(Icons.tv),
            label: 'TV Shows',
          ),
          NavigationDestination(
            icon: Icon(Icons.storage_outlined),
            selectedIcon: Icon(Icons.storage),
            label: 'Local',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          context.router.push(const SyncRoute());
        },
        icon: const Icon(Icons.download),
        label: const Text('Downloads'),
      ),
    );
  }
}

class _MoviesTab extends StatelessWidget {
  const _MoviesTab();

  @override
  Widget build(BuildContext context) {
    return _MediaListTab(
      includeItemTypes: const [BaseItemKind.movie],
      emptyTitle: 'No movies found',
      emptySubtitle: 'Check your Jellyfin library connection',
      leadingIcon: Icons.movie,
    );
  }
}

class _ShowsTab extends StatelessWidget {
  const _ShowsTab();

  @override
  Widget build(BuildContext context) {
    return _MediaListTab(
      includeItemTypes: const [BaseItemKind.series],
      emptyTitle: 'No shows found',
      emptySubtitle: 'Check your Jellyfin library connection',
      leadingIcon: Icons.tv,
    );
  }
}

class _LocalTab extends StatefulWidget {
  const _LocalTab();

  @override
  State<_LocalTab> createState() => _LocalTabState();
}

class _LocalTabState extends State<_LocalTab> {
  late final MediaRepository _mediaRepository = getIt<MediaRepository>();
  late final LocalServerRepository _localServerRepository =
      getIt<LocalServerRepository>();
  late Future<List<MediaItem>> _localMediaFuture;

  @override
  void initState() {
    super.initState();
    _localMediaFuture = _loadLocalMedia();
  }

  Future<List<MediaItem>> _loadLocalMedia() async {
    final result = await _mediaRepository.getLocalMedia();
    return result.fold((failure) => throw failure, (items) => items);
  }

  Future<void> _refresh() async {
    setState(() {
      _localMediaFuture = _loadLocalMedia();
    });
    await _localMediaFuture;
  }

  Future<void> _toggleServer(LocalServerStatus status) async {
    if (status.state == LocalServerState.running ||
        status.state == LocalServerState.starting) {
      await _localServerRepository.stopServer();
      return;
    }

    await _localServerRepository.startServer();
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          StreamBuilder(
            stream: _localServerRepository.watchStatus(),
            builder: (context, snapshot) {
              final status = snapshot.data?.fold(
                (_) => const LocalServerStatus(state: LocalServerState.error),
                (status) => status,
              );

              final effectiveStatus =
                  status ??
                  const LocalServerStatus(state: LocalServerState.stopped);
              final isBusy =
                  effectiveStatus.state == LocalServerState.starting ||
                  effectiveStatus.state == LocalServerState.stopping;
              final isRunning =
                  effectiveStatus.state == LocalServerState.running;

              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Local Server',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Status: ${effectiveStatus.state.name}',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      if (effectiveStatus.baseUrl != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          effectiveStatus.baseUrl!,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: isBusy
                            ? null
                            : () => _toggleServer(effectiveStatus),
                        icon: Icon(
                          isRunning
                              ? Icons.stop_circle_outlined
                              : Icons.play_circle_outline,
                        ),
                        label: Text(isRunning ? 'Stop Server' : 'Start Server'),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          FutureBuilder<List<MediaItem>>(
            future: _localMediaFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                final error = snapshot.error;
                return _ErrorState(message: _failureMessage(error));
              }

              final items = snapshot.data ?? [];
              if (items.isEmpty) {
                return _EmptyState(
                  title: 'No local media yet',
                  subtitle: 'Download some media to see it here',
                  icon: Icons.folder_open,
                );
              }

              return Column(
                children: items
                    .map(
                      (item) => _MediaListTile(
                        item: item,
                        leadingIcon: Icons.folder,
                        onDownload: null,
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MediaListTab extends StatefulWidget {
  const _MediaListTab({
    required this.includeItemTypes,
    required this.emptyTitle,
    required this.emptySubtitle,
    required this.leadingIcon,
  });

  final List<BaseItemKind> includeItemTypes;
  final String emptyTitle;
  final String emptySubtitle;
  final IconData leadingIcon;

  @override
  State<_MediaListTab> createState() => _MediaListTabState();
}

class _MediaListTabState extends State<_MediaListTab> {
  late final GetMediaItemsUseCase _getMediaItemsUseCase =
      getIt<GetMediaItemsUseCase>();
  late final SyncRepository _syncRepository = getIt<SyncRepository>();
  late final MediaRepository _mediaRepository = getIt<MediaRepository>();
  late Future<List<MediaItem>> _itemsFuture;
  final Set<String> _syncingIds = {};

  @override
  void initState() {
    super.initState();
    _itemsFuture = _loadItems();
  }

  Future<List<MediaItem>> _loadItems() async {
    final result = await _getMediaItemsUseCase(
      GetMediaItemsParams(
        parentId: '',
        includeItemTypes: widget.includeItemTypes,
      ),
    );
    return result.fold((failure) => throw failure, (items) {
      if (widget.includeItemTypes.isEmpty) {
        return items;
      }
      final allowedTypes = widget.includeItemTypes
          .map((type) => type.name.toLowerCase().trim())
          .toSet();
      return items
          .where((item) => allowedTypes.contains(item.type.name))
          .toList();
    });
  }

  Future<void> _refresh() async {
    setState(() {
      _itemsFuture = _loadItems();
    });
    await _itemsFuture;
  }

  Future<void> _startSync(MediaItem item) async {
    if (_syncingIds.contains(item.id)) {
      return;
    }

    setState(() => _syncingIds.add(item.id));
    final createResult = await _syncRepository.createSyncTask(
      mediaId: item.id,
      mediaName: item.name,
      mediaType: item.type.name,
    );

    final syncResult = await createResult.fold(
      (failure) async => Left<Failure, String>(failure),
      (task) => _syncRepository.downloadMedia(
        mediaId: item.id,
        taskId: task.id,
        onProgress: (_, _) {},
      ),
    );

    if (!mounted) {
      return;
    }

    await syncResult.fold(
      (failure) async {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(failure.message)));
      },
      (localPath) async {
        await _mediaRepository.saveMediaInfo(
          item.copyWith(isSynced: true, localPath: localPath),
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Queued ${item.name} for download.')),
          );
        }
      },
    );

    if (!mounted) {
      return;
    }
    setState(() => _syncingIds.remove(item.id));
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: FutureBuilder<List<MediaItem>>(
        future: _itemsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return _ErrorState(message: _failureMessage(snapshot.error));
          }

          final items = snapshot.data ?? [];
          if (items.isEmpty) {
            return _EmptyState(
              title: widget.emptyTitle,
              subtitle: widget.emptySubtitle,
              icon: widget.leadingIcon,
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              final isSyncing = _syncingIds.contains(item.id);
              return _MediaListTile(
                item: item,
                leadingIcon: widget.leadingIcon,
                onDownload: isSyncing ? null : () => _startSync(item),
                trailing: isSyncing
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.download_outlined),
              );
            },
          );
        },
      ),
    );
  }
}

class _MediaListTile extends StatelessWidget {
  const _MediaListTile({
    required this.item,
    required this.leadingIcon,
    required this.onDownload,
    this.trailing,
  });

  final MediaItem item;
  final IconData leadingIcon;
  final VoidCallback? onDownload;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Container(
          width: 56,
          height: 80,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceVariant,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(leadingIcon),
        ),
        title: Text(item.name),
        subtitle: Text(_mediaSubtitle(item)),
        trailing: onDownload == null
            ? trailing
            : IconButton(
                icon: trailing ?? const Icon(Icons.download_outlined),
                onPressed: onDownload,
              ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 80, color: Theme.of(context).colorScheme.outline),
          const SizedBox(height: 16),
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: Theme.of(context).colorScheme.outline,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.outline,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        message,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: Theme.of(context).colorScheme.error,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}

String _mediaSubtitle(MediaItem item) {
  final year = item.year?.toString();
  final genres = item.genres.isNotEmpty ? item.genres.join(' • ') : null;
  final parts = [year, genres].where((part) => part != null && part.isNotEmpty);
  if (parts.isNotEmpty) {
    return parts.join(' • ');
  }

  if (item.type == MediaType.series && item.seasonCount != null) {
    return '${item.seasonCount} seasons';
  }

  return item.type.name;
}

String _failureMessage(Object? error) {
  if (error is Failure) {
    return error.message;
  }
  return 'Something went wrong. Please try again.';
}

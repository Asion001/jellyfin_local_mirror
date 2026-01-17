import 'package:auto_route/auto_route.dart';
import 'package:dartz/dartz.dart' hide State;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:jellyfin_dart/jellyfin_dart.dart' hide MediaType;
import 'package:jellyfin_local_mirror/config/app_router.gr.dart';
import 'package:jellyfin_local_mirror/core/di/injection.dart';
import 'package:jellyfin_local_mirror/core/error/failures.dart';
import 'package:jellyfin_local_mirror/core/settings/app_settings.dart';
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
  late final AppSettings _settings = getIt<AppSettings>();
  final GlobalKey<_MediaListTabState> _moviesTabKey =
      GlobalKey<_MediaListTabState>();
  final GlobalKey<_MediaListTabState> _showsTabKey =
      GlobalKey<_MediaListTabState>();
  final GlobalKey<_LocalTabState> _localTabKey = GlobalKey<_LocalTabState>();
  final TextEditingController _searchController = TextEditingController();
  final ValueNotifier<String> _searchQuery = ValueNotifier<String>('');
  bool _showSearchBar = false;

  Future<void> _openSettings() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        return _DownloadSettingsSheet(settings: _settings);
      },
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchQuery.dispose();
    super.dispose();
  }

  void _toggleSearchBar() {
    setState(() {
      _showSearchBar = !_showSearchBar;
      if (!_showSearchBar) {
        _searchController.clear();
        _searchQuery.value = '';
      }
    });
  }

  Future<void> _refreshCurrentTab() async {
    if (_selectedIndex == 0) {
      await _moviesTabKey.currentState?.refresh();
      return;
    }
    if (_selectedIndex == 1) {
      await _showsTabKey.currentState?.refresh();
      return;
    }
    await _localTabKey.currentState?.refresh();
  }

  void _refreshLocalTab() {
    _localTabKey.currentState?.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Media Library'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              _toggleSearchBar();
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshCurrentTab,
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              _openSettings();
            },
          ),
        ],
        bottom: _showSearchBar
            ? PreferredSize(
                preferredSize: const Size.fromHeight(64),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) {
                      setState(() {
                        _searchQuery.value = value;
                      });
                    },
                    decoration: InputDecoration(
                      hintText:
                          'Search ${_selectedIndex == 0
                              ? 'movies'
                              : _selectedIndex == 1
                              ? 'shows'
                              : 'local'}',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchController.text.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                setState(() {
                                  _searchController.clear();
                                  _searchQuery.value = '';
                                });
                              },
                            ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      isDense: true,
                    ),
                  ),
                ),
              )
            : null,
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _MoviesTab(
            key: _moviesTabKey,
            searchQuery: _searchQuery,
            onMediaSynced: _refreshLocalTab,
          ),
          _ShowsTab(
            key: _showsTabKey,
            searchQuery: _searchQuery,
            onMediaSynced: _refreshLocalTab,
          ),
          _LocalTab(
            key: _localTabKey,
            searchQuery: _searchQuery,
          ),
        ],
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
  const _MoviesTab({required this.searchQuery, this.onMediaSynced, super.key});

  final ValueListenable<String> searchQuery;
  final VoidCallback? onMediaSynced;

  @override
  Widget build(BuildContext context) {
    return _MediaListTab(
      includeItemTypes: const [BaseItemKind.movie],
      emptyTitle: 'No movies found',
      emptySubtitle: 'Check your Jellyfin library connection',
      leadingIcon: Icons.movie,
      searchQuery: searchQuery,
      onMediaSynced: onMediaSynced,
    );
  }
}

class _ShowsTab extends StatelessWidget {
  const _ShowsTab({required this.searchQuery, this.onMediaSynced, super.key});

  final ValueListenable<String> searchQuery;
  final VoidCallback? onMediaSynced;

  @override
  Widget build(BuildContext context) {
    return _MediaListTab(
      includeItemTypes: const [BaseItemKind.series],
      emptyTitle: 'No shows found',
      emptySubtitle: 'Check your Jellyfin library connection',
      leadingIcon: Icons.tv,
      searchQuery: searchQuery,
      onMediaSynced: onMediaSynced,
    );
  }
}

class _LocalTab extends StatefulWidget {
  const _LocalTab({required this.searchQuery, super.key});

  final ValueListenable<String> searchQuery;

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

  Future<void> refresh() async {
    await _refresh();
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
              return ValueListenableBuilder<String>(
                valueListenable: widget.searchQuery,
                builder: (context, query, _) {
                  final normalizedQuery = query.trim().toLowerCase();
                  final filtered = normalizedQuery.isEmpty
                      ? items
                      : items.where((item) {
                          final nameMatch = item.name.toLowerCase().contains(
                            normalizedQuery,
                          );
                          final pathMatch = (item.localPath ?? '')
                              .toLowerCase()
                              .contains(
                                normalizedQuery,
                              );
                          final seriesMatch = (item.seriesName ?? '')
                              .toLowerCase()
                              .contains(normalizedQuery);
                          return nameMatch || pathMatch || seriesMatch;
                        }).toList();

                  if (filtered.isEmpty) {
                    return _EmptyState(
                      title: normalizedQuery.isEmpty
                          ? 'No local media yet'
                          : 'No matches',
                      subtitle: normalizedQuery.isEmpty
                          ? 'Download some media to see it here'
                          : 'Try a different search term',
                      icon: Icons.folder_open,
                    );
                  }

                  return Column(
                    children: filtered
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
    required this.searchQuery,
    required this.onMediaSynced,
    Key? key,
  }) : super(key: key);

  final List<BaseItemKind> includeItemTypes;
  final String emptyTitle;
  final String emptySubtitle;
  final IconData leadingIcon;
  final ValueListenable<String> searchQuery;
  final VoidCallback? onMediaSynced;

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
    final items = await result.fold(
      (failure) => Future<List<MediaItem>>.error(failure),
      (items) async {
        if (widget.includeItemTypes.isEmpty) {
          return items;
        }
        final allowedTypes = widget.includeItemTypes
            .map((type) => type.name.toLowerCase().trim())
            .toSet();
        final filtered = items
            .where((item) => allowedTypes.contains(item.type.name))
            .toList();
        final localResult = await _mediaRepository.getLocalMedia();
        final localItems = localResult.fold(
          (_) => const <MediaItem>[],
          (items) => items,
        );
        final localById = {
          for (final item in localItems)
            if (item.id.isNotEmpty) item.id: item,
        };
        return filtered
            .map((item) {
              final local = localById[item.id];
              if (local == null) {
                return item;
              }
              return item.copyWith(
                isSynced: true,
                localPath: local.localPath,
              );
            })
            .toList(growable: false);
      },
    );
    return items;
  }

  Future<void> refresh() async {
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
        mediaItem: item,
        onStart: (path) {
          if (!mounted) {
            return;
          }
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Saving to: $path')));
        },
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
        widget.onMediaSynced?.call();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Downloaded ${item.name}.')),
          );
        }
      },
    );

    if (!mounted) {
      return;
    }
    setState(() => _syncingIds.remove(item.id));
    await refresh();
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: refresh,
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
          return ValueListenableBuilder<String>(
            valueListenable: widget.searchQuery,
            builder: (context, query, _) {
              final normalizedQuery = query.trim().toLowerCase();
              final filtered = normalizedQuery.isEmpty
                  ? items
                  : items.where((item) {
                      final nameMatch = item.name.toLowerCase().contains(
                        normalizedQuery,
                      );
                      final seriesMatch = (item.seriesName ?? '')
                          .toLowerCase()
                          .contains(normalizedQuery);
                      return nameMatch || seriesMatch;
                    }).toList();

              if (filtered.isEmpty) {
                return _EmptyState(
                  title: normalizedQuery.isEmpty
                      ? widget.emptyTitle
                      : 'No matches',
                  subtitle: normalizedQuery.isEmpty
                      ? widget.emptySubtitle
                      : 'Try a different search term',
                  icon: widget.leadingIcon,
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final item = filtered[index];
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
                        : const Icon(Icons.sync),
                  );
                },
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
    final isSynced = item.isSynced ?? false;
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
        trailing: isSynced
            ? const _SyncedLabel()
            : onDownload == null
            ? trailing
            : IconButton(
                icon: trailing ?? const Icon(Icons.sync),
                onPressed: onDownload,
              ),
      ),
    );
  }
}

class _SyncedLabel extends StatelessWidget {
  const _SyncedLabel();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        'Synced',
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: Theme.of(context).colorScheme.onPrimaryContainer,
        ),
      ),
    );
  }
}

class _DownloadSettingsSheet extends StatefulWidget {
  const _DownloadSettingsSheet({required this.settings});

  final AppSettings settings;

  @override
  State<_DownloadSettingsSheet> createState() => _DownloadSettingsSheetState();
}

class _DownloadSettingsSheetState extends State<_DownloadSettingsSheet> {
  String? _storedRoot;
  String? _effectiveRoot;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final stored = await widget.settings.getDownloadRoot();
    final effective = await widget.settings.getEffectiveDownloadRoot();
    if (!mounted) {
      return;
    }
    setState(() {
      _storedRoot = stored;
      _effectiveRoot = effective;
      _isLoading = false;
    });
  }

  Future<void> _pickFolder() async {
    final selected = await FilePicker.platform.getDirectoryPath(
      dialogTitle: 'Select download folder',
    );
    if (selected == null || selected.trim().isEmpty) {
      return;
    }
    await widget.settings.setDownloadRoot(selected);
    await _load();
  }

  Future<void> _resetToDefault() async {
    await widget.settings.setDownloadRoot(null);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 8,
          bottom: 16 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Download folder',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
              )
            else ...[
              Text(
                _effectiveRoot ?? 'Unknown',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 6),
              Text(
                _storedRoot == null
                    ? 'Using default folder'
                    : 'Custom folder set',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.outline,
                ),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isLoading ? null : _pickFolder,
                    icon: const Icon(Icons.folder_open),
                    label: const Text('Choose folder'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextButton(
                    onPressed: _isLoading ? null : _resetToDefault,
                    child: const Text('Reset default'),
                  ),
                ),
              ],
            ),
          ],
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
  final localPath =
      (item.localPath != null && item.localPath!.trim().isNotEmpty)
      ? 'Saved: ${item.localPath}'
      : null;
  final parts = [
    year,
    genres,
    localPath,
  ].where((part) => part != null && part.isNotEmpty);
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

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
import 'package:jellyfin_local_mirror/features/auth/domain/entities/server_connection.dart';
import 'package:jellyfin_local_mirror/features/auth/domain/repositories/auth_repository.dart';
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
  late final AuthRepository _authRepository = getIt<AuthRepository>();
  final GlobalKey<_MediaListTabState> _moviesTabKey =
      GlobalKey<_MediaListTabState>();
  final GlobalKey<_MediaListTabState> _showsTabKey =
      GlobalKey<_MediaListTabState>();
  final GlobalKey<_LocalTabState> _localTabKey = GlobalKey<_LocalTabState>();
  final TextEditingController _searchController = TextEditingController();
  final ValueNotifier<String> _searchQuery = ValueNotifier<String>('');
  bool _showSearchBar = false;
  ServerConnection? _connection;

  @override
  void initState() {
    super.initState();
    _loadConnection();
  }

  Future<void> _loadConnection() async {
    final result = await _authRepository.getCurrentConnection();
    if (!mounted) {
      return;
    }
    result.fold(
      (_) => null,
      (connection) {
        setState(() {
          _connection = connection;
        });
      },
    );
  }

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
            tabKey: _moviesTabKey,
            searchQuery: _searchQuery,
            onMediaSynced: _refreshLocalTab,
            connection: _connection,
          ),
          _ShowsTab(
            tabKey: _showsTabKey,
            searchQuery: _searchQuery,
            onMediaSynced: _refreshLocalTab,
            connection: _connection,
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
  const _MoviesTab({
    required this.searchQuery,
    required this.tabKey,
    this.onMediaSynced,
    this.connection,
  });

  final ValueListenable<String> searchQuery;
  final VoidCallback? onMediaSynced;
  final GlobalKey<_MediaListTabState> tabKey;
  final ServerConnection? connection;

  @override
  Widget build(BuildContext context) {
    return _MediaListTab(
      key: tabKey,
      includeItemTypes: const [BaseItemKind.movie],
      emptyTitle: 'No movies found',
      emptySubtitle: 'Check your Jellyfin library connection',
      leadingIcon: Icons.movie,
      searchQuery: searchQuery,
      onMediaSynced: onMediaSynced,
      connection: connection,
    );
  }
}

class _ShowsTab extends StatelessWidget {
  const _ShowsTab({
    required this.searchQuery,
    required this.tabKey,
    this.onMediaSynced,
    this.connection,
  });

  final ValueListenable<String> searchQuery;
  final VoidCallback? onMediaSynced;
  final GlobalKey<_MediaListTabState> tabKey;
  final ServerConnection? connection;

  @override
  Widget build(BuildContext context) {
    return _MediaListTab(
      key: tabKey,
      includeItemTypes: const [BaseItemKind.series],
      emptyTitle: 'No shows found',
      emptySubtitle: 'Check your Jellyfin library connection',
      leadingIcon: Icons.tv,
      searchQuery: searchQuery,
      onMediaSynced: onMediaSynced,
      connection: connection,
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
    super.key,
    required this.includeItemTypes,
    required this.emptyTitle,
    required this.emptySubtitle,
    required this.leadingIcon,
    required this.searchQuery,
    required this.onMediaSynced,
    this.connection,
  });

  final List<BaseItemKind> includeItemTypes;
  final String emptyTitle;
  final String emptySubtitle;
  final IconData leadingIcon;
  final ValueListenable<String> searchQuery;
  final VoidCallback? onMediaSynced;
  final ServerConnection? connection;

  @override
  State<_MediaListTab> createState() => _MediaListTabState();
}

class _MediaListTabState extends State<_MediaListTab> {
  static const int _pageSize = 50;
  late final GetMediaItemsUseCase _getMediaItemsUseCase =
      getIt<GetMediaItemsUseCase>();
  late final SyncRepository _syncRepository = getIt<SyncRepository>();
  late final MediaRepository _mediaRepository = getIt<MediaRepository>();
  final ScrollController _scrollController = ScrollController();
  List<MediaItem> _items = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  Failure? _error;
  final Set<String> _syncingIds = {};

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadInitial();
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    setState(() {
      _isLoading = true;
      _isLoadingMore = false;
      _hasMore = true;
      _error = null;
      _items = [];
    });
    await _fetchNextPage(startIndex: 0, reset: true);
    if (!mounted) {
      return;
    }
    setState(() {
      _isLoading = false;
    });
  }

  Future<List<MediaItem>> _loadPage(int startIndex) async {
    final result = await _getMediaItemsUseCase(
      GetMediaItemsParams(
        parentId: '',
        includeItemTypes: widget.includeItemTypes,
        limit: _pageSize,
        startIndex: startIndex,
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

  Future<void> _fetchNextPage({
    required int startIndex,
    bool reset = false,
  }) async {
    if (_isLoadingMore || (!_hasMore && !reset)) {
      return;
    }
    setState(() {
      _isLoadingMore = true;
      _error = null;
    });
    try {
      final pageItems = await _loadPage(startIndex);
      if (!mounted) {
        return;
      }
      setState(() {
        if (reset) {
          _items = pageItems;
        } else {
          _items = [..._items, ...pageItems];
        }
        _hasMore = pageItems.length >= _pageSize;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = error is Failure
            ? error
            : ServerFailure('Failed to load media items.');
        _hasMore = false;
      });
    } finally {
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoadingMore = false;
      });
    }
  }

  void _onScroll() {
    if (!_scrollController.hasClients) {
      return;
    }
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 200) {
      _fetchNextPage(startIndex: _items.length);
    }
  }

  Future<void> refresh() async {
    await _loadInitial();
  }

  Future<void> _startSync(MediaItem item) async {
    if (item.type != MediaType.movie && item.type != MediaType.episode) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Downloads are only supported for movies or episodes.'),
        ),
      );
      return;
    }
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

  void _openShowSeasons(MediaItem item) {
    if (item.type != MediaType.series) {
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => ShowSeasonsPage(
          series: item,
          connection: widget.connection,
          onMediaSynced: widget.onMediaSynced,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: refresh,
      child: ValueListenableBuilder<String>(
        valueListenable: widget.searchQuery,
        builder: (context, query, _) {
          final normalizedQuery = query.trim().toLowerCase();
          final filtered = normalizedQuery.isEmpty
              ? _items
              : _items.where((item) {
                  final nameMatch = item.name.toLowerCase().contains(
                    normalizedQuery,
                  );
                  final seriesMatch = (item.seriesName ?? '')
                      .toLowerCase()
                      .contains(normalizedQuery);
                  return nameMatch || seriesMatch;
                }).toList();

          final hasError = _error != null;
          final showEmpty = !hasError && !_isLoading && filtered.isEmpty;
          final showLoadingMore = _isLoadingMore && filtered.isNotEmpty;
          final itemCount = (showEmpty || hasError || _isLoading)
              ? 1
              : filtered.length + (showLoadingMore ? 1 : 0);

          return ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.all(16),
            itemCount: itemCount,
            itemBuilder: (context, index) {
              if (_isLoading) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              if (hasError) {
                return _ErrorState(message: _failureMessage(_error));
              }

              if (showEmpty) {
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

              if (showLoadingMore && index == itemCount - 1) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                );
              }

              final item = filtered[index];
              final isSyncing = _syncingIds.contains(item.id);
              final canDownload =
                  item.type == MediaType.movie ||
                  item.type == MediaType.episode;
              final trailingIcon = item.type == MediaType.series
                  ? const Icon(Icons.chevron_right)
                  : const Icon(Icons.sync);
              final badges = _mediaBadges(item, context);
              return _MediaListTile(
                item: item,
                leadingIcon: widget.leadingIcon,
                connection: widget.connection,
                onTap: item.type == MediaType.series
                    ? () => _openShowSeasons(item)
                    : null,
                onDownload: (!canDownload || isSyncing)
                    ? null
                    : () => _startSync(item),
                badges: badges,
                trailing: isSyncing
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : trailingIcon,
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
    this.connection,
    this.onTap,
    this.badges = const [],
    this.trailing,
  });

  final MediaItem item;
  final IconData leadingIcon;
  final VoidCallback? onDownload;
  final ServerConnection? connection;
  final VoidCallback? onTap;
  final List<Widget> badges;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final isSynced = item.isSynced ?? false;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        onTap: onTap,
        leading: _MediaCoverImage(
          item: item,
          connection: connection,
          fallbackIcon: leadingIcon,
        ),
        title: Text(item.name),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_mediaSubtitle(item)),
            if (badges.isNotEmpty) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: badges,
              ),
            ],
          ],
        ),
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

class _MediaCoverImage extends StatelessWidget {
  const _MediaCoverImage({
    required this.item,
    required this.connection,
    required this.fallbackIcon,
  });

  final MediaItem item;
  final ServerConnection? connection;
  final IconData fallbackIcon;

  @override
  Widget build(BuildContext context) {
    const width = 56.0;
    const height = 80.0;
    final imageUrl = _buildPrimaryImageUrl(item, connection);
    final placeholder = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceVariant,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(fallbackIcon),
    );

    if (imageUrl == null) {
      return placeholder;
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.network(
        imageUrl,
        width: width,
        height: height,
        fit: BoxFit.cover,
        headers: _imageHeaders(connection),
        errorBuilder: (_, __, ___) => placeholder,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) {
            return child;
          }
          return Container(
            width: width,
            height: height,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceVariant,
              borderRadius: BorderRadius.circular(8),
            ),
            alignment: Alignment.center,
            child: const SizedBox(
              height: 16,
              width: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        },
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

class ShowSeasonsPage extends StatefulWidget {
  const ShowSeasonsPage({
    super.key,
    required this.series,
    required this.connection,
    this.onMediaSynced,
  });

  final MediaItem series;
  final ServerConnection? connection;
  final VoidCallback? onMediaSynced;

  @override
  State<ShowSeasonsPage> createState() => _ShowSeasonsPageState();
}

class _ShowSeasonsPageState extends State<ShowSeasonsPage> {
  late final MediaRepository _mediaRepository = getIt<MediaRepository>();
  late final SyncRepository _syncRepository = getIt<SyncRepository>();
  late Future<List<MediaItem>> _seasonsFuture;
  final Set<String> _syncingSeasonIds = {};

  @override
  void initState() {
    super.initState();
    _seasonsFuture = _loadSeasons();
  }

  Future<List<MediaItem>> _loadSeasons() async {
    final result = await _mediaRepository.getSeasons(widget.series.id);
    return result.fold((failure) => throw failure, (items) => items);
  }

  Future<void> _refresh() async {
    setState(() {
      _seasonsFuture = _loadSeasons();
    });
    await _seasonsFuture;
  }

  Future<void> _syncSeason(MediaItem season) async {
    if (_syncingSeasonIds.contains(season.id)) {
      return;
    }
    setState(() => _syncingSeasonIds.add(season.id));

    final episodesResult = await _mediaRepository.getEpisodes(
      seriesId: widget.series.id,
      seasonId: season.id,
    );

    if (!mounted) {
      return;
    }

    await episodesResult.fold(
      (failure) async {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(failure.message)));
      },
      (episodes) async {
        if (episodes.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('No episodes in ${season.name}.')),
          );
          return;
        }
        for (final episode in episodes) {
          await _downloadEpisode(episode, showSnackbars: false);
          if (!mounted) {
            return;
          }
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Finished syncing ${season.name}.')),
        );
      },
    );

    if (!mounted) {
      return;
    }
    setState(() => _syncingSeasonIds.remove(season.id));
    await _refresh();
  }

  Future<void> _syncEntireShowWithDialog() async {
    final seasons = await _loadSeasons().catchError((_) => <MediaItem>[]);
    if (!mounted) {
      return;
    }

    if (seasons.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No seasons available to sync.')),
      );
      return;
    }

    final progress = _ProgressController(total: 0, label: 'Preparing...');
    StateSetter? dialogSetState;
    var cancelled = false;
    var dialogClosed = false;

    final dialog = showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            dialogSetState = setState;
            return _ProgressDialog(
              title: 'Syncing entire show',
              progress: progress,
              onCancel: () {
                cancelled = true;
                dialogClosed = true;
                Navigator.of(context).pop();
              },
            );
          },
        );
      },
    );

    await Future<void>.delayed(Duration.zero);

    var syncedCount = 0;
    var totalEpisodes = 0;
    for (final season in seasons) {
      final episodesResult = await _mediaRepository.getEpisodes(
        seriesId: widget.series.id,
        seasonId: season.id,
      );
      final episodes = episodesResult.fold(
        (_) => <MediaItem>[],
        (items) => items,
      );
      totalEpisodes += episodes.length;
      dialogSetState?.call(() {
        progress
          ..total = totalEpisodes
          ..label = 'Found $totalEpisodes episodes...';
      });
    }

    for (final season in seasons) {
      if (cancelled) {
        break;
      }
      final episodesResult = await _mediaRepository.getEpisodes(
        seriesId: widget.series.id,
        seasonId: season.id,
      );
      final episodes = episodesResult.fold(
        (_) => <MediaItem>[],
        (items) => items,
      );
      for (final episode in episodes) {
        if (cancelled) {
          break;
        }
        await _downloadEpisode(episode, showSnackbars: false);
        syncedCount += 1;
        dialogSetState?.call(() {
          progress
            ..current = syncedCount
            ..total = totalEpisodes
            ..label = 'Syncing ${season.name}';
        });
      }
    }

    if (mounted && !dialogClosed && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
    await dialog;
    if (!mounted) {
      return;
    }
    if (!cancelled) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Finished syncing ${widget.series.name}.')),
      );
    }
    await _refresh();
  }

  Future<void> _downloadEpisode(
    MediaItem episode, {
    bool showSnackbars = true,
  }) async {
    if (episode.type != MediaType.episode) {
      return;
    }

    final createResult = await _syncRepository.createSyncTask(
      mediaId: episode.id,
      mediaName: episode.name,
      mediaType: episode.type.name,
    );

    final syncResult = await createResult.fold(
      (failure) async => Left<Failure, String>(failure),
      (task) => _syncRepository.downloadMedia(
        mediaId: episode.id,
        taskId: task.id,
        mediaItem: episode,
        onStart: (path) {
          if (!mounted || !showSnackbars) {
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
        if (!showSnackbars) {
          return;
        }
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(failure.message)));
      },
      (localPath) async {
        await _mediaRepository.saveMediaInfo(
          episode.copyWith(isSynced: true, localPath: localPath),
        );
        widget.onMediaSynced?.call();
        if (mounted && showSnackbars) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Downloaded ${episode.name}.')),
          );
        }
      },
    );
  }

  void _openSeason(MediaItem season) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => SeasonEpisodesPage(
          series: widget.series,
          season: season,
          connection: widget.connection,
          onMediaSynced: widget.onMediaSynced,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.series.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refresh,
          ),
          IconButton(
            icon: const Icon(Icons.download_for_offline),
            onPressed: _syncEntireShowWithDialog,
            tooltip: 'Sync entire show',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<MediaItem>>(
          future: _seasonsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return _ErrorState(message: _failureMessage(snapshot.error));
            }

            final seasons = snapshot.data ?? [];
            if (seasons.isEmpty) {
              return const _EmptyState(
                title: 'No seasons found',
                subtitle: 'This show does not list any seasons yet',
                icon: Icons.tv_off,
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: seasons.length,
              itemBuilder: (context, index) {
                final season = seasons[index];
                final isSyncing = _syncingSeasonIds.contains(season.id);
                final badges = _mediaBadges(season, context);
                return _MediaListTile(
                  item: season,
                  leadingIcon: Icons.folder,
                  connection: widget.connection,
                  onTap: () => _openSeason(season),
                  onDownload: isSyncing ? null : () => _syncSeason(season),
                  badges: badges,
                  trailing: isSyncing
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.download_for_offline),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class SeasonEpisodesPage extends StatefulWidget {
  const SeasonEpisodesPage({
    super.key,
    required this.series,
    required this.season,
    required this.connection,
    this.onMediaSynced,
  });

  final MediaItem series;
  final MediaItem season;
  final ServerConnection? connection;
  final VoidCallback? onMediaSynced;

  @override
  State<SeasonEpisodesPage> createState() => _SeasonEpisodesPageState();
}

class _SeasonEpisodesPageState extends State<SeasonEpisodesPage> {
  late final MediaRepository _mediaRepository = getIt<MediaRepository>();
  late final SyncRepository _syncRepository = getIt<SyncRepository>();
  late Future<List<MediaItem>> _episodesFuture;
  final Set<String> _syncingIds = {};

  @override
  void initState() {
    super.initState();
    _episodesFuture = _loadEpisodes();
  }

  Future<List<MediaItem>> _loadEpisodes() async {
    final result = await _mediaRepository.getEpisodes(
      seriesId: widget.series.id,
      seasonId: widget.season.id,
    );
    return result.fold((failure) => throw failure, (items) => items);
  }

  Future<void> _refresh() async {
    setState(() {
      _episodesFuture = _loadEpisodes();
    });
    await _episodesFuture;
  }

  Future<void> _startSync(MediaItem episode) async {
    if (episode.type != MediaType.episode) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Downloads are only supported for episodes.'),
        ),
      );
      return;
    }
    if (_syncingIds.contains(episode.id)) {
      return;
    }

    setState(() => _syncingIds.add(episode.id));
    await _downloadEpisode(episode, showSnackbars: true);

    if (!mounted) {
      return;
    }
    setState(() => _syncingIds.remove(episode.id));
    await _refresh();
  }

  Future<void> _downloadEpisode(
    MediaItem episode, {
    bool showSnackbars = true,
  }) async {
    final createResult = await _syncRepository.createSyncTask(
      mediaId: episode.id,
      mediaName: episode.name,
      mediaType: episode.type.name,
    );

    final syncResult = await createResult.fold(
      (failure) async => Left<Failure, String>(failure),
      (task) => _syncRepository.downloadMedia(
        mediaId: episode.id,
        taskId: task.id,
        mediaItem: episode,
        onStart: (path) {
          if (!mounted || !showSnackbars) {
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
        if (!showSnackbars) {
          return;
        }
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(failure.message)));
      },
      (localPath) async {
        await _mediaRepository.saveMediaInfo(
          episode.copyWith(isSynced: true, localPath: localPath),
        );
        widget.onMediaSynced?.call();
        if (mounted && showSnackbars) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Downloaded ${episode.name}.')),
          );
        }
      },
    );
  }

  Future<void> _syncAllEpisodesWithDialog() async {
    final episodes = await _loadEpisodes().catchError((_) => <MediaItem>[]);
    if (!mounted) {
      return;
    }

    if (episodes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No episodes available to sync.')),
      );
      return;
    }

    final progress = _ProgressController(
      total: episodes.length,
      label: 'Syncing episodes...',
    );
    StateSetter? dialogSetState;
    var cancelled = false;
    var dialogClosed = false;

    final dialog = showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            dialogSetState = setState;
            return _ProgressDialog(
              title: 'Sync all episodes',
              progress: progress,
              onCancel: () {
                cancelled = true;
                dialogClosed = true;
                Navigator.of(context).pop();
              },
            );
          },
        );
      },
    );

    await Future<void>.delayed(Duration.zero);

    var synced = 0;
    for (final episode in episodes) {
      if (cancelled) {
        break;
      }
      await _downloadEpisode(episode, showSnackbars: false);
      synced += 1;
      dialogSetState?.call(() {
        progress
          ..current = synced
          ..label = 'Synced $synced of ${episodes.length}';
      });
    }

    if (mounted && !dialogClosed && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
    await dialog;
    if (!mounted) {
      return;
    }
    if (!cancelled) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Finished syncing ${widget.season.name}.')),
      );
    }
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.series.name} · ${widget.season.name}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refresh,
          ),
          IconButton(
            icon: const Icon(Icons.download_for_offline),
            onPressed: _syncAllEpisodesWithDialog,
            tooltip: 'Sync all episodes',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<MediaItem>>(
          future: _episodesFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return _ErrorState(message: _failureMessage(snapshot.error));
            }

            final episodes = snapshot.data ?? [];
            if (episodes.isEmpty) {
              return const _EmptyState(
                title: 'No episodes found',
                subtitle: 'This season does not list any episodes yet',
                icon: Icons.play_disabled,
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: episodes.length,
              itemBuilder: (context, index) {
                final episode = episodes[index];
                final isSyncing = _syncingIds.contains(episode.id);
                final badges = _mediaBadges(episode, context);
                return _MediaListTile(
                  item: episode,
                  leadingIcon: Icons.play_circle_outline,
                  connection: widget.connection,
                  onDownload: isSyncing ? null : () => _startSync(episode),
                  badges: badges,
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

  Future<void> _openAccounts() async {
    if (!mounted) {
      return;
    }
    Navigator.of(context).pop();
    await context.router.push(const AccountManagementRoute());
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
            const SizedBox(height: 24),
            Divider(color: theme.colorScheme.outlineVariant),
            const SizedBox(height: 12),
            Text(
              'Account',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.manage_accounts),
              title: const Text('Manage accounts'),
              subtitle: const Text('Switch or logout from servers'),
              trailing: const Icon(Icons.chevron_right),
              onTap: _openAccounts,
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

class _ProgressController {
  _ProgressController({required this.total, required this.label}) : current = 0;

  int total;
  int current;
  String label;

  double get fraction => total <= 0 ? 0 : current / total;
}

class _ProgressDialog extends StatelessWidget {
  const _ProgressDialog({
    required this.title,
    required this.progress,
    required this.onCancel,
  });

  final String title;
  final _ProgressController progress;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(progress.label),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: progress.total <= 0 ? null : progress.fraction,
          ),
          const SizedBox(height: 8),
          if (progress.total > 0)
            Text('${progress.current} / ${progress.total}'),
        ],
      ),
      actions: [
        TextButton(
          onPressed: onCancel,
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}

String _mediaSubtitle(MediaItem item) {
  final seriesName =
      (item.seriesName != null && item.seriesName!.trim().isNotEmpty)
      ? item.seriesName
      : null;
  final seasonEpisode = _formatSeasonEpisode(item);
  final year = item.year?.toString();
  final genres = item.genres.isNotEmpty ? item.genres.join(' • ') : null;
  final localPath =
      (item.localPath != null && item.localPath!.trim().isNotEmpty)
      ? 'Saved: ${item.localPath}'
      : null;
  final parts = [
    seriesName,
    seasonEpisode,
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

  if (item.type == MediaType.season && item.seasonNumber != null) {
    return 'Season ${item.seasonNumber}';
  }

  return item.type.name;
}

List<Widget> _mediaBadges(MediaItem item, BuildContext context) {
  final badges = <Widget>[];
  if (item.type == MediaType.series) {
    if (item.seasonCount != null) {
      badges.add(_countBadge(context, 'Seasons', item.seasonCount!));
    }
    if (item.episodeCount != null) {
      badges.add(_countBadge(context, 'Episodes', item.episodeCount!));
    }
  }
  if (item.type == MediaType.season && item.seasonNumber != null) {
    badges.add(_labelBadge(context, 'Season ${item.seasonNumber}'));
  }
  if (item.type == MediaType.episode && item.episodeNumber != null) {
    badges.add(_labelBadge(context, 'Episode ${item.episodeNumber}'));
  }
  return badges;
}

Widget _countBadge(BuildContext context, String label, int value) {
  return _labelBadge(context, '$label $value');
}

Widget _labelBadge(BuildContext context, String label) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.primaryContainer,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      label,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
        color: Theme.of(context).colorScheme.onPrimaryContainer,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

String? _formatSeasonEpisode(MediaItem item) {
  if (item.seasonNumber == null && item.episodeNumber == null) {
    return null;
  }
  final season = item.seasonNumber != null ? 'S${item.seasonNumber}' : null;
  final episode = item.episodeNumber != null ? 'E${item.episodeNumber}' : null;
  final parts = [
    season,
    episode,
  ].where((part) => part != null && part.isNotEmpty);
  return parts.isEmpty ? null : parts.join(' • ');
}

String? _buildPrimaryImageUrl(MediaItem item, ServerConnection? connection) {
  final baseUrl = connection?.url.trim();
  final tag = item.imageTag?.trim();
  if (baseUrl == null || baseUrl.isEmpty || tag == null || tag.isEmpty) {
    return null;
  }

  final uri = Uri.parse(baseUrl);
  final normalizedBasePath = (uri.path == '/' || uri.path.isEmpty)
      ? ''
      : (uri.path.endsWith('/')
            ? uri.path.substring(0, uri.path.length - 1)
            : uri.path);
  final imagePath = normalizedBasePath.isEmpty
      ? '/Items/${item.id}/Images/Primary'
      : '$normalizedBasePath/Items/${item.id}/Images/Primary';

  return uri
      .replace(
        path: imagePath,
        queryParameters: {
          'tag': tag,
          'quality': '90',
        },
      )
      .toString();
}

Map<String, String>? _imageHeaders(ServerConnection? connection) {
  final token = connection?.accessToken;
  if (token == null || token.trim().isEmpty) {
    return null;
  }
  return {'X-Emby-Token': token};
}

String _failureMessage(Object? error) {
  if (error is Failure) {
    return error.message;
  }
  return 'Something went wrong. Please try again.';
}

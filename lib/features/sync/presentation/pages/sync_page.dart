import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:jellyfin_local_mirror/config/routes.dart';

/// Sync page for managing download tasks
class SyncPage extends StatelessWidget {
  const SyncPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Downloads'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go(AppRoutes.media),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () {
              // TODO: Clear completed downloads
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSectionHeader(context, 'Active Downloads', 2),
          const SizedBox(height: 12),
          _buildDownloadCard(
            context,
            title: 'Movie Title 1',
            progress: 0.65,
            status: 'Downloading',
            isActive: true,
          ),
          const SizedBox(height: 8),
          _buildDownloadCard(
            context,
            title: 'TV Show S01E01',
            progress: 0.35,
            status: 'Downloading',
            isActive: true,
          ),
          const SizedBox(height: 24),
          _buildSectionHeader(context, 'Queued', 3),
          const SizedBox(height: 12),
          _buildDownloadCard(
            context,
            title: 'Movie Title 2',
            progress: 0.0,
            status: 'Queued',
            isActive: false,
          ),
          const SizedBox(height: 8),
          _buildDownloadCard(
            context,
            title: 'TV Show S01E02',
            progress: 0.0,
            status: 'Queued',
            isActive: false,
          ),
          const SizedBox(height: 8),
          _buildDownloadCard(
            context,
            title: 'TV Show S01E03',
            progress: 0.0,
            status: 'Queued',
            isActive: false,
          ),
          const SizedBox(height: 24),
          _buildSectionHeader(context, 'Completed', 5),
          const SizedBox(height: 12),
          _buildDownloadCard(
            context,
            title: 'Movie Title 3',
            progress: 1.0,
            status: 'Completed',
            isActive: false,
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            ElevatedButton.icon(
              onPressed: () {
                // TODO: Pause all downloads
              },
              icon: const Icon(Icons.pause),
              label: const Text('Pause All'),
            ),
            ElevatedButton.icon(
              onPressed: () {
                // TODO: Resume all downloads
              },
              icon: const Icon(Icons.play_arrow),
              label: const Text('Resume All'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title, int count) {
    return Row(
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            count.toString(),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.bold,
                ),
          ),
        ),
      ],
    );
  }

  Widget _buildDownloadCard(
    BuildContext context, {
    required String title,
    required double progress,
    required String status,
    required bool isActive,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (isActive)
                  IconButton(
                    icon: const Icon(Icons.pause_circle_outline),
                    onPressed: () {
                      // TODO: Pause download
                    },
                  )
                else if (progress < 1.0)
                  IconButton(
                    icon: const Icon(Icons.play_circle_outline),
                    onPressed: () {
                      // TODO: Resume download
                    },
                  ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    // TODO: Cancel download
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: progress,
              backgroundColor:
                  Theme.of(context).colorScheme.surfaceVariant,
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  status,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.secondary,
                      ),
                ),
                Text(
                  '${(progress * 100).toStringAsFixed(0)}%',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

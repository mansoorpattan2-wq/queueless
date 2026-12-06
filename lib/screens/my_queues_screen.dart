import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:intl/intl.dart';

import '../core/constants/app_config.dart';
import '../core/database/app_database.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/app_components.dart';
import '../core/widgets/responsive_layout.dart';
import '../providers/app_providers.dart';
import 'create_request_screen.dart';
import 'request_details_screen.dart';
import 'user_profile_screen.dart';

class MyQueuesScreen extends ConsumerStatefulWidget {
  const MyQueuesScreen({super.key});
  @override
  ConsumerState<MyQueuesScreen> createState() => _MyQueuesScreenState();
}

class _MyQueuesScreenState extends ConsumerState<MyQueuesScreen> {
  Future<void> _sync() async {
    final busy = ref.read(syncBusyProvider);
    if (busy) return;
    ref.read(syncBusyProvider.notifier).setBusy(true);
    try {
      await ref.read(syncServiceProvider).syncAll();
    } finally {
      ref.read(syncBusyProvider.notifier).setBusy(false);
    }
  }

  Future<void> _refresh() async {
    final busy = ref.read(syncBusyProvider);
    if (busy) return;
    ref.read(syncBusyProvider.notifier).setBusy(true);
    try {
      if (!AppConfig.hasBackend) {
        ref
            .read(refreshMessageProvider.notifier)
            .setMessage('Offline mode: cached requests remain available.');
        return;
      }
      await ref.read(syncServiceProvider).syncAll();
      ref.read(refreshMessageProvider.notifier).setMessage(null);
    } catch (_) {
      ref
          .read(refreshMessageProvider.notifier)
          .setMessage('Could not refresh. Cached requests remain available.');
    } finally {
      ref.read(syncBusyProvider.notifier).setBusy(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(connectivityProvider, (previous, next) {
      final wasOnline =
          previous?.asData?.value.any((e) => e != ConnectivityResult.none) ??
          false;
      final isOnline =
          next.asData?.value.any((e) => e != ConnectivityResult.none) ?? false;
      if (isOnline && !wasOnline) unawaited(_sync());
    });
    final requests = ref.watch(requestsProvider);
    final connectivity = ref.watch(connectivityProvider);
    final online =
        connectivity.asData?.value.any((e) => e != ConnectivityResult.none) ??
        false;
    return Scaffold(
      body: SafeArea(
        child: requests.when(
          loading: () => const AppLoadingSkeleton(),
          error: (e, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text('Could not load saved requests. $e'),
            ),
          ),
          data: (items) => _content(items, online),
        ),
      ),
    );
  }

  Widget _content(List<QueueRequest> items, bool online) {
    DateTime? lastSynced;
    for (final request in items) {
      final value = request.lastSyncedAt;
      if (value != null && (lastSynced == null || value.isAfter(lastSynced))) {
        lastSynced = value;
      }
    }
    final categories =
        items
            .map((request) => request.serviceCategory)
            .where((category) => category.trim().isNotEmpty)
            .toSet()
            .toList()
          ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return ResponsiveLayout(
      maxWidth: 1000,
      child: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.only(top: 20, bottom: 20),
          children: [
            Row(
              children: [
                Container(
                  height: 44,
                  width: 44,
                  decoration: BoxDecoration(
                    color: AppTheme.navy,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.hourglass_bottom_rounded,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'QueueLess',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.navy,
                        ),
                      ),
                      Text(
                        "Your time matters. Your queue doesn't.",
                        style: TextStyle(fontSize: 11, color: AppTheme.muted),
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Sync requests',
                      onPressed: ref.watch(syncBusyProvider) ? null : _sync,
                      icon: ref.watch(syncBusyProvider)
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.sync_rounded),
                    ),
                    IconButton(
                      tooltip: 'Open profile',
                      onPressed: () => Navigator.of(context).push(
                        PageRouteBuilder<void>(
                          transitionDuration: const Duration(milliseconds: 320),
                          pageBuilder: (_, animation, secondaryAnimation) =>
                              const UserProfileScreen(),
                          transitionsBuilder: (
                            _,
                            animation,
                            secondaryAnimation,
                            child,
                          ) => FadeTransition(opacity: animation, child: child),
                        ),
                      ),
                      icon: const Icon(Icons.person_outline_rounded),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 30),
            const Text(
              'My queues',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: AppTheme.navy,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Here is what is happening with your queues.',
              style: TextStyle(color: AppTheme.muted),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: online
                    ? const Color(0xFFEAF2FF)
                    : const Color(0xFFFFF7E8),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(
                    online ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                    color: online ? AppTheme.blue : Colors.orange,
                    size: 20,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      '${online ? 'Online' : 'Offline'} · ${lastSynced == null ? 'Not synced yet' : 'Last synced ${DateFormat.jm().format(lastSynced)}'}',
                      style: const TextStyle(
                        color: AppTheme.navy,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (!AppConfig.hasBackend)
                    const Tooltip(
                      message: 'Backend URL is not configured',
                      child: Icon(
                        Icons.info_outline,
                        color: AppTheme.muted,
                        size: 18,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            TextField(
              onChanged: (value) =>
                  ref.read(requestSearchProvider.notifier).setQuery(value),
              decoration: const InputDecoration(
                labelText: 'Search requests',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                PopupMenuButton<String>(
                  tooltip: 'Filter status',
                  onSelected: (value) => ref
                      .read(requestStatusFilterProvider.notifier)
                      .select(value == 'all' ? null : value),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'all', child: Text('All statuses')),
                    PopupMenuItem(value: 'synced', child: Text('Synced')),
                    PopupMenuItem(value: 'pending', child: Text('Pending')),
                    PopupMenuItem(value: 'failed', child: Text('Failed')),
                    PopupMenuItem(
                      value: 'conflict',
                      child: Text('Needs attention'),
                    ),
                  ],
                  child: const Chip(
                    avatar: Icon(Icons.tune_rounded, size: 18),
                    label: Text('Status'),
                  ),
                ),
                PopupMenuButton<RequestSort>(
                  tooltip: 'Sort requests',
                  onSelected: (value) =>
                      ref.read(requestSortProvider.notifier).select(value),
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: RequestSort.newest,
                      child: Text('Newest first'),
                    ),
                    PopupMenuItem(
                      value: RequestSort.oldest,
                      child: Text('Oldest first'),
                    ),
                    PopupMenuItem(
                      value: RequestSort.category,
                      child: Text('Category'),
                    ),
                    PopupMenuItem(
                      value: RequestSort.location,
                      child: Text('Location'),
                    ),
                  ],
                  child: const Chip(
                    avatar: Icon(Icons.sort_rounded, size: 18),
                    label: Text('Sort'),
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Filter category',
                  onSelected: (value) => ref
                      .read(requestCategoryFilterProvider.notifier)
                      .select(value == 'all' ? null : value),
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      value: 'all',
                      child: Text('All categories'),
                    ),
                    ...categories.map(
                      (category) =>
                          PopupMenuItem(value: category, child: Text(category)),
                    ),
                  ],
                  child: const Chip(
                    avatar: Icon(Icons.category_outlined, size: 18),
                    label: Text('Category'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                _tab('Active', 0),
                const SizedBox(width: 8),
                _tab('Previous', 1),
                const SizedBox(width: 8),
                _tab('Saved', 2),
              ],
            ),
            const SizedBox(height: 18),
            ..._filtered(items).map(
              (r) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _requestCard(r),
              ),
            ),
            if (_filtered(items).isEmpty) _emptyState(),
            const SizedBox(height: 12),
            SizedBox(
              height: 54,
              child: FilledButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const CreateRequestScreen(),
                  ),
                ),
                icon: const Icon(Icons.add),
                label: const Text(
                  'Create new request',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<QueueRequest> _filtered(List<QueueRequest> items) {
    final filter = ref.watch(queueFilterProvider);
    var result = switch (filter) {
      QueueFilter.active =>
        items.where((r) => r.syncStatus == 'synced').toList(),
      QueueFilter.previous =>
        items.where((r) => r.syncStatus == 'conflict').toList(),
      QueueFilter.saved => items.where((r) => r.isSaved).toList(),
    };

    final query = ref.watch(requestSearchProvider).trim().toLowerCase();
    if (query.isNotEmpty) {
      result = result.where((request) {
        return request.serviceCategory.toLowerCase().contains(query) ||
            request.location.toLowerCase().contains(query) ||
            request.customerName.toLowerCase().contains(query) ||
            (request.serverToken?.toLowerCase().contains(query) ?? false);
      }).toList();
    }

    final status = ref.watch(requestStatusFilterProvider);
    if (status != null) {
      result = result.where((request) => request.syncStatus == status).toList();
    }

    final category = ref.watch(requestCategoryFilterProvider);
    if (category != null) {
      result = result
          .where((request) => request.serviceCategory == category)
          .toList();
    }

    final sort = ref.watch(requestSortProvider);
    switch (sort) {
      case RequestSort.newest:
        result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      case RequestSort.oldest:
        result.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      case RequestSort.category:
        result.sort(
          (a, b) => a.serviceCategory.toLowerCase().compareTo(
            b.serviceCategory.toLowerCase(),
          ),
        );
      case RequestSort.location:
        result.sort(
          (a, b) =>
              a.location.toLowerCase().compareTo(b.location.toLowerCase()),
        );
    }
    return result;
  }

  Widget _tab(String label, int index) {
    final filter = switch (index) {
      0 => QueueFilter.active,
      1 => QueueFilter.previous,
      _ => QueueFilter.saved,
    };
    final selected = ref.watch(queueFilterProvider) == filter;
    return Expanded(
      child: InkWell(
        onTap: () => ref.read(queueFilterProvider.notifier).select(filter),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? AppTheme.navy : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppTheme.navy : AppTheme.border,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? Colors.white : AppTheme.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  Widget _requestCard(QueueRequest r) => InkWell(
    onTap: () => Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RequestDetailsScreen(requestId: r.id)),
    ),
    borderRadius: BorderRadius.circular(18),
    child: Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.medical_services_outlined, color: AppTheme.blue),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  r.serviceCategory,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                tooltip: r.isSaved ? 'Remove from saved' : 'Save queue',
                onPressed: () =>
                    ref.read(requestRepositoryProvider).toggleSaved(r.id),
                icon: Icon(
                  r.isSaved
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_outline_rounded,
                  color: r.isSaved ? AppTheme.royal : AppTheme.muted,
                ),
              ),
              AppStatusBadge(status: r.syncStatus),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            r.location,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: AppTheme.navy,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            r.syncStatus == 'synced'
                ? 'Token ${r.serverToken}'
                : 'Not confirmed yet · ${r.customerName}',
            style: const TextStyle(color: AppTheme.muted),
          ),
          if (r.syncStatus != 'synced')
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => ref.read(syncServiceProvider).syncOne(r.id),
                icon: const Icon(Icons.refresh),
                label: const Text('Retry sync'),
              ),
            ),
        ],
      ),
    ),
  );

  Widget _emptyState() => const AppEmptyState(
    title: 'Nothing here yet',
    message: 'Your queue requests will appear here.',
  );
}

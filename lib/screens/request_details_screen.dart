import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../core/theme/app_theme.dart';
import '../core/widgets/app_components.dart';
import '../core/widgets/responsive_layout.dart';
import '../providers/app_providers.dart';

class RequestDetailsScreen extends ConsumerWidget {
  const RequestDetailsScreen({super.key, required this.requestId});
  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final request = ref.watch(requestProvider(requestId));
    return Scaffold(
      appBar: AppBar(title: const Text('Request details')),
      body: SafeArea(
        child: request.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => AppEmptyState(
            title: 'Could not load request',
            message: '$e',
            icon: Icons.error_outline_rounded,
          ),
          data: (r) {
            if (r == null) {
              return const AppEmptyState(
                title: 'Request not found',
                message: 'This request is not available on this device.',
              );
            }
            final synced = r.syncStatus == 'synced' && r.serverToken != null;
            final syncBusy = ref.watch(syncBusyProvider);

            return ResponsiveLayout(
              maxWidth: 760,
              child: ListView(
                padding: const EdgeInsets.only(top: 12, bottom: 28),
                children: [
                  AppCard(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              synced
                                  ? Icons.check_circle_rounded
                                  : Icons.schedule_rounded,
                              color: synced
                                  ? AppTheme.success
                                  : AppTheme.warning,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                synced
                                    ? 'Confirmed by server'
                                    : _status(r.syncStatus),
                                style: TextStyle(
                                  color: synced
                                      ? AppTheme.success
                                      : AppTheme.warning,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            AppStatusBadge(status: r.syncStatus),
                            IconButton(
                              tooltip: r.isSaved
                                  ? 'Remove from saved'
                                  : 'Save queue',
                              onPressed: () => ref
                                  .read(requestRepositoryProvider)
                                  .toggleSaved(r.id),
                              icon: Icon(
                                r.isSaved
                                    ? Icons.bookmark_rounded
                                    : Icons.bookmark_outline_rounded,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        Text(
                          'Official queue token',
                          style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          synced ? r.serverToken! : 'Not confirmed yet',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w900,
                                color: synced
                                    ? AppTheme.royal
                                    : AppTheme.warning,
                              ),
                        ),
                        if (!synced) ...[
                          const SizedBox(height: 14),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppTheme.warning.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(
                                AppTheme.radiusMedium,
                              ),
                              border: Border.all(
                                color: AppTheme.warning.withValues(alpha: 0.24),
                              ),
                            ),
                            child: const Text(
                              'Not confirmed yet — waiting for server acceptance.',
                              style: TextStyle(height: 1.45),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  AppSectionHeader(title: 'Request information'),
                  const SizedBox(height: 12),
                  _row(
                    context,
                    'Service category',
                    r.serviceCategory,
                    Icons.category_outlined,
                  ),
                  _row(
                    context,
                    'Location',
                    r.location,
                    Icons.location_on_outlined,
                  ),
                  _row(
                    context,
                    'Customer name',
                    r.customerName,
                    Icons.person_outline_rounded,
                  ),
                  if (r.notes?.isNotEmpty == true)
                    _row(context, 'Notes', r.notes!, Icons.notes_rounded),
                  _row(
                    context,
                    'Created',
                    DateFormat.yMMMd().add_jm().format(r.createdAt),
                    Icons.calendar_today_outlined,
                  ),
                  _row(
                    context,
                    'Last synchronized',
                    r.lastSyncedAt == null
                        ? 'Not synced yet'
                        : DateFormat.yMMMd().add_jm().format(r.lastSyncedAt!),
                    Icons.sync_rounded,
                  ),
                  if (r.lastError != null) ...[
                    const SizedBox(height: 4),
                    Card(
                      child: ListTile(
                        leading: const Icon(
                          Icons.error_outline_rounded,
                          color: Colors.red,
                        ),
                        title: const Text('Sync issue'),
                        subtitle: Text(r.lastError!),
                      ),
                    ),
                  ],
                  if (!synced) ...[
                    const SizedBox(height: 18),
                    AppButton(
                      label: syncBusy ? 'Retrying…' : 'Retry sync',
                      loading: syncBusy,
                      icon: Icons.refresh_rounded,
                      onPressed: r.syncStatus == 'syncing'
                          ? null
                          : () async {
                              ref.read(syncBusyProvider.notifier).setBusy(true);
                              try {
                                await ref
                                    .read(syncServiceProvider)
                                    .syncOne(r.id);
                              } finally {
                                ref
                                    .read(syncBusyProvider.notifier)
                                    .setBusy(false);
                              }
                            },
                    ),
                  ],
                  const SizedBox(height: 12),
                  Text(
                    'Local request ID: ${r.id}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  String _status(String status) => switch (status) {
    'local_only' => 'Saved on this device',
    'pending' => 'Pending sync',
    'syncing' => 'Syncing',
    'failed' => 'Sync failed',
    'conflict' => 'Needs attention',
    _ => status,
  };

  Widget _row(BuildContext context, String label, String value, IconData icon) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Container(
          height: 38,
          width: 38,
          decoration: BoxDecoration(
            color: colors.primaryContainer,
            borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
          ),
          child: Icon(icon, size: 20, color: colors.primary),
        ),
        title: Text(
          label,
          style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}

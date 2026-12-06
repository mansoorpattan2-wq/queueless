import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import '../services/api_service.dart';
import '../services/request_repository.dart';
import '../services/sync_service.dart';
import '../services/notification_service.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(database.close);
  return database;
});
final requestRepositoryProvider = Provider<RequestRepository>(
  (ref) => RequestRepository(ref.watch(databaseProvider)),
);
final apiServiceProvider = Provider<ApiService>((ref) => ApiService());
final syncServiceProvider = Provider<SyncService>(
  (ref) => SyncService(
    ref.watch(requestRepositoryProvider),
    ref.watch(apiServiceProvider),
    Connectivity(),
    onAccepted: (requestId, queueToken) async {
      await ref
          .read(notificationServiceProvider)
          .showRequestAccepted(requestId: requestId, queueToken: queueToken);
    },
  ),
);
final notificationServiceProvider = Provider<NotificationService>((ref) {
  final service = NotificationService();
  return service;
});
final requestsProvider = StreamProvider(
  (ref) => ref.watch(requestRepositoryProvider).watchAll(),
);
final requestProvider = StreamProvider.family(
  (ref, String id) => ref.watch(requestRepositoryProvider).watchById(id),
);
final connectivityProvider = StreamProvider(
  (ref) => Connectivity().onConnectivityChanged,
);
final syncBusyProvider = NotifierProvider<SyncBusyNotifier, bool>(
  SyncBusyNotifier.new,
);

final refreshMessageProvider =
    NotifierProvider<RefreshMessageNotifier, String?>(
      RefreshMessageNotifier.new,
    );

final savedRequestsProvider = StreamProvider<List<QueueRequest>>(
  (ref) => ref.watch(requestRepositoryProvider).watchSaved(),
);

final pendingRequestsProvider = FutureProvider<List<QueueRequest>>(
  (ref) => ref.watch(requestRepositoryProvider).getPending(),
);

final requestSearchProvider = NotifierProvider<RequestSearchNotifier, String>(
  RequestSearchNotifier.new,
);

final requestStatusFilterProvider =
    NotifierProvider<RequestStatusFilterNotifier, String?>(
      RequestStatusFilterNotifier.new,
    );

final requestCategoryFilterProvider =
    NotifierProvider<RequestCategoryFilterNotifier, String?>(
      RequestCategoryFilterNotifier.new,
    );

final requestSortProvider = NotifierProvider<RequestSortNotifier, RequestSort>(
  RequestSortNotifier.new,
);

final isOnlineProvider = Provider<AsyncValue<bool>>((ref) {
  final connectivity = ref.watch(connectivityProvider);
  return connectivity.when(
    data: (results) => AsyncValue.data(
      results.any((result) => result != ConnectivityResult.none),
    ),
    loading: () => const AsyncValue.loading(),
    error: (error, stack) => AsyncValue.error(error, stack),
  );
});

enum QueueFilter { active, previous, saved }

enum RequestSort { newest, oldest, category, location }

final queueFilterProvider = NotifierProvider<QueueFilterNotifier, QueueFilter>(
  QueueFilterNotifier.new,
);

class SyncBusyNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void setBusy(bool value) => state = value;
}

class RefreshMessageNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setMessage(String? message) => state = message;
}

class QueueFilterNotifier extends Notifier<QueueFilter> {
  @override
  QueueFilter build() => QueueFilter.active;

  void select(QueueFilter value) => state = value;
}

class RequestSearchNotifier extends Notifier<String> {
  @override
  String build() => '';
  void setQuery(String value) => state = value;
}

class RequestStatusFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void select(String? value) => state = value;
}

class RequestCategoryFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void select(String? value) => state = value;
}

class RequestSortNotifier extends Notifier<RequestSort> {
  @override
  RequestSort build() => RequestSort.newest;
  void select(RequestSort value) => state = value;
}

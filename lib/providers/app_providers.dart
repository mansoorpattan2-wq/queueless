import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import '../services/api_service.dart';
import '../services/request_repository.dart';
import '../services/sync_service.dart';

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
  ),
);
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

class SyncBusyNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void setBusy(bool value) => state = value;
}

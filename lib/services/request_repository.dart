import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../core/database/app_database.dart';

class RequestRepository {
  RequestRepository(this.database);
  final AppDatabase database;
  static const _uuid = Uuid();

  Stream<List<QueueRequest>> watchAll() => database.watchRequests();
  Stream<QueueRequest?> watchById(String id) => database.watchRequest(id);
  Future<QueueRequest?> getById(String id) => database.getRequest(id);
  Future<List<QueueRequest>> getPending() => database.getPendingRequests();
  Stream<List<QueueRequest>> watchSaved() => database.watchSavedRequests();

  Future<String> create({
    required String serviceCategory,
    required String location,
    required String customerName,
    String? notes,
  }) async {
    final now = DateTime.now();
    final id = _uuid.v4();
    await database
        .into(database.queueRequests)
        .insert(
          QueueRequestsCompanion.insert(
            id: id,
            serviceCategory: serviceCategory.trim(),
            location: location.trim(),
            customerName: customerName.trim(),
            notes: Value(
              notes == null || notes.trim().isEmpty ? null : notes.trim(),
            ),
            syncStatus: const Value('local_only'),
            idempotencyKey: _uuid.v4(),
            createdAt: now,
            updatedAt: now,
          ),
        );
    return id;
  }

  Future<void> setStatus(String id, String status, {String? error}) async {
    await (database.update(
      database.queueRequests,
    )..where((t) => t.id.equals(id))).write(
      QueueRequestsCompanion(
        syncStatus: Value(status),
        lastError: Value(error),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> saveAccepted(
    String id, {
    required String token,
    required int version,
    required DateTime acceptedAt,
  }) async {
    await (database.update(
      database.queueRequests,
    )..where((t) => t.id.equals(id))).write(
      QueueRequestsCompanion(
        syncStatus: const Value('synced'),
        serverToken: Value(token),
        serverVersion: Value(version),
        lastError: const Value(null),
        lastSyncedAt: Value(acceptedAt),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<List<QueueRequest>> getSaved() => database.getSavedRequests();

  Future<void> setSaved(String id, bool saved) async {
    await (database.update(
      database.queueRequests,
    )..where((table) => table.id.equals(id))).write(
      QueueRequestsCompanion(
        isSaved: Value(saved),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> toggleSaved(String id) async {
    final request = await getById(id);
    if (request != null) await setSaved(id, !request.isSaved);
  }
}

import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

class QueueRequests extends Table {
  TextColumn get id => text()();
  TextColumn get serviceCategory => text()();
  TextColumn get location => text()();
  TextColumn get customerName => text()();
  TextColumn get notes => text().nullable()();
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();
  TextColumn get idempotencyKey => text().unique()();
  TextColumn get serverToken => text().nullable()();
  IntColumn get serverVersion => integer().nullable()();
  TextColumn get lastError => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get lastSyncedAt => dateTime().nullable()();
  BoolColumn get isSaved => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DriftDatabase(tables: [QueueRequests])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 1) await m.createAll();
      if (from == 1) {
        await m.addColumn(queueRequests, queueRequests.isSaved);
      }
    },
  );

  Stream<List<QueueRequest>> watchRequests() => (select(
    queueRequests,
  )..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).watch();

  Future<List<QueueRequest>> getRequests() => (select(
    queueRequests,
  )..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).get();

  Future<QueueRequest?> getRequest(String id) =>
      (select(queueRequests)..where((t) => t.id.equals(id))).getSingleOrNull();

  Stream<QueueRequest?> watchRequest(String id) => (select(
    queueRequests,
  )..where((t) => t.id.equals(id))).watchSingleOrNull();

  Future<List<QueueRequest>> getPendingRequests() =>
      (select(queueRequests)
            ..where(
              (t) => t.syncStatus.isIn(['local_only', 'pending', 'failed']),
            )
            ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
          .get();

  Stream<List<QueueRequest>> watchSavedRequests() =>
      (select(queueRequests)
            ..where((table) => table.isSaved.equals(true))
            ..orderBy([(table) => OrderingTerm.desc(table.updatedAt)]))
          .watch();

  Future<List<QueueRequest>> getSavedRequests() =>
      (select(queueRequests)
            ..where((table) => table.isSaved.equals(true))
            ..orderBy([(table) => OrderingTerm.desc(table.updatedAt)]))
          .get();
}

LazyDatabase _openConnection() => LazyDatabase(() async {
  final directory = await getApplicationDocumentsDirectory();
  final file = File(p.join(directory.path, 'queueless.sqlite'));
  return NativeDatabase.createInBackground(file);
});

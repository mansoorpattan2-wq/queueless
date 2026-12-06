import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:queueless/core/database/app_database.dart';
import 'package:queueless/services/request_repository.dart';

void main() {
  AppDatabase? database;
  RequestRepository? repository;

  tearDown(() async {
    final current = database;
    database = null;
    repository = null;
    await current?.close();
  });

  test(
    'creates and reads local requests with a stable idempotency key',
    () async {
      database = AppDatabase.forTesting(NativeDatabase.memory());
      repository = RequestRepository(database!);
      final id = await repository!.create(
        serviceCategory: 'Hospital',
        location: 'City Care',
        customerName: 'Maya',
        notes: 'Morning appointment',
      );
      final request = await repository!.getById(id);

      expect(request, isNotNull);
      expect(request!.syncStatus, 'local_only');
      expect(request.idempotencyKey, isNotEmpty);
      expect(request.notes, 'Morning appointment');
      expect(await repository!.getPending(), hasLength(1));
      final originalKey = request.idempotencyKey;
      await repository!.setStatus(id, 'failed', error: 'offline');
      expect((await repository!.getById(id))!.idempotencyKey, originalKey);
      expect(await repository!.getById('missing-id'), isNull);
    },
  );

  test(
    'persists offline requests after closing and reopening the database',
    () async {
      final directory = await Directory.systemTemp.createTemp('queueless-db-');
      final file = File(
        '${directory.path}${Platform.pathSeparator}requests.sqlite',
      );
      AppDatabase? fileDatabase;
      try {
        fileDatabase = AppDatabase.forTesting(NativeDatabase(file));
        final firstRepository = RequestRepository(fileDatabase);
        final id = await firstRepository.create(
          serviceCategory: 'Clinic',
          location: 'North Clinic',
          customerName: 'Ari',
        );
        final keyBeforeRestart = (await firstRepository.getById(id))!
            .idempotencyKey;
        await fileDatabase.close();
        fileDatabase = AppDatabase.forTesting(NativeDatabase(file));

        final request = await RequestRepository(fileDatabase).getById(id);
        expect(request, isNotNull);
        expect(request!.syncStatus, 'local_only');
        expect(request.idempotencyKey, keyBeforeRestart);
        expect(request.serverToken, isNull);
      } finally {
        await fileDatabase?.close();
        await directory.delete(recursive: true);
      }
    },
  );

  test('stores server tokens only with an accepted sync update', () async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = RequestRepository(database!);
    final id = await repository!.create(
      serviceCategory: 'Banking',
      location: 'Central Branch',
      customerName: 'Sam',
    );
    await repository!.setStatus(id, 'syncing');
    expect((await repository!.getById(id))!.serverToken, isNull);

    await repository!.saveAccepted(
      id,
      token: 'Q-REAL-27',
      version: 2,
      acceptedAt: DateTime.utc(2026, 12, 5),
    );
    final request = (await repository!.getById(id))!;
    expect(request.syncStatus, 'synced');
    expect(request.serverToken, 'Q-REAL-27');
    expect(request.serverVersion, 2);
    expect(request.lastSyncedAt, isNotNull);
  });

  test('persists saved queue state with the local database', () async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = RequestRepository(database!);
    final id = await repository!.create(
      serviceCategory: 'Pharmacy',
      location: 'Central Pharmacy',
      customerName: 'Nia',
    );

    await repository!.toggleSaved(id);
    expect((await repository!.getById(id))!.isSaved, isTrue);
    expect(await repository!.getSaved(), hasLength(1));

    await repository!.toggleSaved(id);
    expect((await repository!.getById(id))!.isSaved, isFalse);
    expect(await repository!.getSaved(), isEmpty);
  });
}

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:queueless/core/database/app_database.dart';
import 'package:queueless/services/api_service.dart';
import 'package:queueless/services/request_repository.dart';
import 'package:queueless/services/sync_service.dart';

class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.respond);
  final FutureOr<ResponseBody> Function(RequestOptions options) respond;
  final submittedKeys = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.method == 'POST') {
      final body = options.data is String
          ? jsonDecode(options.data as String) as Map<String, dynamic>
          : Map<String, dynamic>.from(options.data as Map);
      submittedKeys.add(body['idempotency_key'] as String);
    }
    return await respond(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody jsonResponse(Object body, {int status = 200}) =>
    ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

void main() {
  late AppDatabase database;
  late RequestRepository repository;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = RequestRepository(database);
  });

  tearDown(() async => database.close());

  Future<String> createRequest() => repository.create(
    serviceCategory: 'Hospital',
    location: 'City Care',
    customerName: 'Maya',
  );

  SyncService service(
    FakeAdapter adapter, {
    Future<bool> Function()? networkAvailable,
  }) => SyncService(
    repository,
    ApiService(
      dio: Dio(BaseOptions(baseUrl: 'https://queue.test'))
        ..httpClientAdapter = adapter,
    ),
    Connectivity(),
    networkAvailable: networkAvailable ?? () async => true,
  );

  test(
    'keeps an offline request pending without contacting the backend',
    () async {
      final id = await createRequest();
      final adapter = FakeAdapter((_) => jsonResponse({'status': 'accepted'}));

      await service(adapter, networkAvailable: () async => false).syncAll();

      final request = (await repository.getById(id))!;
      expect(request.syncStatus, 'local_only');
      expect(request.serverToken, isNull);
      expect(adapter.submittedKeys, isEmpty);
    },
  );

  test('retries the same request after connectivity returns', () async {
    final id = await createRequest();
    var online = false;
    final adapter = FakeAdapter(
      (options) => options.method == 'GET'
          ? jsonResponse({'status': 'ok'})
          : jsonResponse({
              'request_id': 'server-id-reconnected',
              'status': 'accepted',
              'queue_token': 'Q-RECONNECTED',
              'server_version': 1,
              'accepted_at': '2026-12-05T10:00:00Z',
            }),
    );
    final sync = service(adapter, networkAvailable: () async => online);

    await sync.syncOne(id);
    final pending = (await repository.getById(id))!;
    expect(pending.syncStatus, 'local_only');
    expect(adapter.submittedKeys, isEmpty);

    online = true;
    await sync.syncOne(id);
    final accepted = (await repository.getById(id))!;
    expect(accepted.syncStatus, 'synced');
    expect(accepted.idempotencyKey, pending.idempotencyKey);
    expect(accepted.serverToken, 'Q-RECONNECTED');
  });

  test(
    'coalesces duplicate retries while a slow request is in flight',
    () async {
      final id = await createRequest();
      final postStarted = Completer<void>();
      final releaseResponse = Completer<ResponseBody>();
      final adapter = FakeAdapter((options) {
        if (options.method == 'GET') return jsonResponse({'status': 'ok'});
        if (!postStarted.isCompleted) postStarted.complete();
        return releaseResponse.future;
      });
      final sync = service(adapter);

      final firstRetry = sync.syncOne(id);
      await postStarted.future.timeout(const Duration(seconds: 2));
      expect((await repository.getById(id))!.syncStatus, 'syncing');
      final duplicateRetry = sync.syncOne(id);
      expect(adapter.submittedKeys, hasLength(1));

      releaseResponse.complete(
        jsonResponse({
          'request_id': 'server-id-slow',
          'status': 'accepted',
          'queue_token': 'Q-SLOW-1',
          'server_version': 1,
          'accepted_at': '2026-12-05T10:00:00Z',
        }),
      );
      await Future.wait([firstRetry, duplicateRetry]);
      expect((await repository.getById(id))!.syncStatus, 'synced');
      expect(adapter.submittedKeys, hasLength(1));
    },
  );

  test('retains request after connection loss during submission', () async {
    final id = await createRequest();
    final adapter = FakeAdapter((options) {
      if (options.method == 'GET') return jsonResponse({'status': 'ok'});
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
        message: 'Connection lost during submission',
      );
    });

    await service(adapter).syncOne(id);

    final request = (await repository.getById(id))!;
    expect(request.syncStatus, 'failed');
    expect(request.serverToken, isNull);
    expect(await repository.getById(id), isNotNull);
  });

  test(
    'stores an official token only after accepted backend response',
    () async {
      final id = await createRequest();
      final adapter = FakeAdapter(
        (options) => options.method == 'GET'
            ? jsonResponse({'status': 'ok'})
            : jsonResponse({
                'request_id': 'server-id-8',
                'status': 'accepted',
                'queue_token': 'Q-REAL-8',
                'server_version': 1,
                'accepted_at': '2026-12-05T10:00:00Z',
              }),
      );

      await service(adapter).syncAll();

      final request = (await repository.getById(id))!;
      expect(request.syncStatus, 'synced');
      expect(request.serverToken, 'Q-REAL-8');
      expect(adapter.submittedKeys, [request.idempotencyKey]);
    },
  );

  test('failed retry retains the same idempotency key and no token', () async {
    final id = await createRequest();
    var submitCount = 0;
    final adapter = FakeAdapter((options) {
      if (options.method == 'GET') return jsonResponse({'status': 'ok'});
      submitCount++;
      if (submitCount == 1) {
        return jsonResponse({'message': 'unavailable'}, status: 503);
      }
      return jsonResponse({
        'request_id': 'server-id-9',
        'status': 'accepted',
        'queue_token': 'Q-REAL-9',
        'server_version': 1,
        'accepted_at': '2026-12-05T10:00:00Z',
      });
    });
    final sync = service(adapter);

    await sync.syncOne(id);
    final failed = (await repository.getById(id))!;
    expect(failed.syncStatus, 'failed');
    expect(failed.serverToken, isNull);
    final initialKey = failed.idempotencyKey;

    await sync.syncOne(id);
    final accepted = (await repository.getById(id))!;
    expect(accepted.syncStatus, 'synced');
    expect(accepted.idempotencyKey, initialKey);
    expect(adapter.submittedKeys, [initialKey, initialKey]);
  });

  test('marks server conflicts without manufacturing a token', () async {
    final id = await createRequest();
    final adapter = FakeAdapter(
      (options) => options.method == 'GET'
          ? jsonResponse({'status': 'ok'})
          : jsonResponse({'detail': 'version conflict'}, status: 409),
    );

    await service(adapter).syncOne(id);

    final request = (await repository.getById(id))!;
    expect(request.syncStatus, 'conflict');
    expect(request.serverToken, isNull);
  });

  test('malformed success response remains failed without a token', () async {
    final id = await createRequest();
    final adapter = FakeAdapter(
      (options) => options.method == 'GET'
          ? jsonResponse({'status': 'ok'})
          : jsonResponse({'status': 'accepted', 'queue_token': 'not-enough'}),
    );

    await service(adapter).syncOne(id);

    final request = (await repository.getById(id))!;
    expect(request.syncStatus, 'failed');
    expect(request.serverToken, isNull);
  });
}

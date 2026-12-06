import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:queueless/models/api_models.dart';
import 'package:queueless/services/api_service.dart';

class MockAdapter implements HttpClientAdapter {
  MockAdapter(this.handler);

  final FutureOr<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => await handler(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody jsonBody(Object value, {int status = 200}) =>
    ResponseBody.fromString(
      jsonEncode(value),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

void main() {
  ApiService service(MockAdapter adapter) {
    final dio = Dio(BaseOptions(baseUrl: 'https://queue.test'));
    dio.httpClientAdapter = adapter;
    return ApiService(dio: dio);
  }

  test('GET returns decoded JSON', () async {
    final api = service(MockAdapter((_) => jsonBody({'status': 'ok'})));
    expect(await api.getJson('/health'), {'status': 'ok'});
  });

  test('POST encodes and returns JSON', () async {
    final api = service(
      MockAdapter((options) {
        expect(options.method, 'POST');
        return jsonBody({'request_id': 'server-1', 'status': 'accepted'});
      }),
    );

    final response = await api.postJson('/queue-requests', {
      'service_category': 'Hospital',
    });
    expect(response['status'], 'accepted');
  });

  test('PUT encodes and returns JSON', () async {
    final api = service(
      MockAdapter((options) {
        expect(options.method, 'PUT');
        return jsonBody({'updated': true});
      }),
    );

    final response = await api.putJson('/queue-requests/request-1', {
      'location': 'New location',
    });
    expect(response['updated'], isTrue);
  });

  test('JSON submission and acceptance models serialize safely', () {
    const submission = QueueRequestSubmission(
      idempotencyKey: 'key-1',
      serviceCategory: 'Clinic',
      location: 'City',
      customerName: 'Maya',
      notes: null,
    );
    expect(submission.toJson()['notes'], isNull);

    final acceptance = QueueRequestAcceptance.fromJson({
      'request_id': 'request-1',
      'status': 'accepted',
      'queue_token': 'Q-100',
      'server_version': 2,
      'accepted_at': '2026-12-05T10:00:00Z',
    });
    expect(acceptance.queueToken, 'Q-100');
    expect(acceptance.acceptedAt, DateTime.parse('2026-12-05T10:00:00Z'));
  });

  test('HTTP 401 returns an unauthorized API exception', () async {
    final api = service(
      MockAdapter((_) => jsonBody({'message': 'Unauthorized'}, status: 401)),
    );

    expect(
      () => api.getJson('/protected'),
      throwsA(
        isA<ApiException>().having(
          (error) => error.type,
          'type',
          ApiErrorType.unauthorized,
        ),
      ),
    );
  });

  test('HTTP 500 returns a server API exception', () async {
    final api = service(
      MockAdapter(
        (_) => jsonBody({'message': 'Temporary outage'}, status: 500),
      ),
    );

    expect(
      () => api.postJson('/queue-requests', {}),
      throwsA(
        isA<ApiException>().having(
          (error) => error.type,
          'type',
          ApiErrorType.server,
        ),
      ),
    );
  });

  test('timeout returns a timeout API exception', () async {
    final api = service(
      MockAdapter((options) {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.receiveTimeout,
        );
      }),
    );

    expect(
      () => api.getJson('/health'),
      throwsA(
        isA<ApiException>().having(
          (error) => error.type,
          'type',
          ApiErrorType.timeout,
        ),
      ),
    );
  });

  test('connection loss returns a network API exception', () async {
    final api = service(
      MockAdapter((options) {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        );
      }),
    );

    expect(
      () => api.getJson('/health'),
      throwsA(
        isA<ApiException>().having(
          (error) => error.type,
          'type',
          ApiErrorType.network,
        ),
      ),
    );
  });

  test('malformed acceptance JSON throws invalid response', () {
    expect(
      () => QueueRequestAcceptance.fromJson({'status': 'pending'}),
      throwsA(isA<FormatException>()),
    );
  });
}

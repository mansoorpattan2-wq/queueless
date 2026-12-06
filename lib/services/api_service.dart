import 'package:dio/dio.dart';

import '../core/constants/app_config.dart';
import '../core/database/app_database.dart';
import '../models/api_models.dart';

enum ApiErrorType {
  network,
  timeout,
  unauthorized,
  conflict,
  invalidResponse,
  server,
}

class ApiException implements Exception {
  const ApiException(this.type, this.message, {this.statusCode});

  final ApiErrorType type;
  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ApiService {
  ApiService({Dio? dio})
    : dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: AppConfig.apiBaseUrl,
              connectTimeout: const Duration(seconds: 5),
              receiveTimeout: const Duration(seconds: 10),
              sendTimeout: const Duration(seconds: 10),
              headers: {'Content-Type': 'application/json'},
              validateStatus: (status) => status != null && status < 600,
            ),
          );

  final Dio dio;

  Future<bool> isReachable() async {
    if (dio.options.baseUrl.trim().isEmpty) return false;
    try {
      await getJson(AppConfig.healthPath);
      return true;
    } on ApiException {
      return false;
    }
  }

  Future<Map<String, dynamic>> getJson(String path) async {
    return _execute(() => dio.get<Object?>(path), 'GET', path);
  }

  Future<Map<String, dynamic>> postJson(
    String path,
    Map<String, dynamic> body,
  ) async {
    return _execute(() => dio.post<Object?>(path, data: body), 'POST', path);
  }

  Future<Map<String, dynamic>> putJson(
    String path,
    Map<String, dynamic> body,
  ) async {
    return _execute(() => dio.put<Object?>(path, data: body), 'PUT', path);
  }

  Future<Map<String, dynamic>> submit(QueueRequest request) async {
    final submission = QueueRequestSubmission(
      idempotencyKey: request.idempotencyKey,
      serviceCategory: request.serviceCategory,
      location: request.location,
      customerName: request.customerName,
      notes: request.notes,
    );
    final json = await postJson(AppConfig.requestsPath, submission.toJson());
    final acceptance = QueueRequestAcceptance.fromJson(json);
    return acceptance.toJson();
  }

  Future<Map<String, dynamic>> _execute(
    Future<Response<Object?>> Function() operation,
    String method,
    String path,
  ) async {
    try {
      final response = await operation();
      final statusCode = response.statusCode ?? 0;

      if (statusCode == 401) {
        throw const ApiException(
          ApiErrorType.unauthorized,
          'Authentication required. Please sign in again.',
          statusCode: 401,
        );
      }
      if (statusCode == 409) {
        throw const ApiException(
          ApiErrorType.conflict,
          'The server reported a request conflict.',
          statusCode: 409,
        );
      }
      if (statusCode < 200 || statusCode >= 300) {
        final serverMessage = _responseMessage(response.data);
        throw ApiException(
          statusCode >= 500
              ? ApiErrorType.server
              : ApiErrorType.invalidResponse,
          serverMessage.isEmpty
              ? '$method request failed with HTTP $statusCode.'
              : serverMessage,
          statusCode: statusCode,
        );
      }

      if (response.data is Map) {
        return Map<String, dynamic>.from(response.data! as Map);
      }
      throw const ApiException(
        ApiErrorType.invalidResponse,
        'The server returned an invalid JSON response.',
      );
    } on ApiException {
      rethrow;
    } on DioException catch (error) {
      final statusCode = error.response?.statusCode;
      if (statusCode == 401) {
        throw const ApiException(
          ApiErrorType.unauthorized,
          'Authentication required. Please sign in again.',
          statusCode: 401,
        );
      }
      if (statusCode == 409) {
        throw const ApiException(
          ApiErrorType.conflict,
          'The server reported a request conflict.',
          statusCode: 409,
        );
      }
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.sendTimeout ||
          error.type == DioExceptionType.receiveTimeout) {
        throw ApiException(
          ApiErrorType.timeout,
          'The request timed out. Please try again.',
          statusCode: error.response?.statusCode,
        );
      }
      if (error.type == DioExceptionType.connectionError) {
        throw const ApiException(
          ApiErrorType.network,
          'No internet connection or the server is unavailable.',
        );
      }
      if (statusCode != null && statusCode >= 500) {
        throw ApiException(
          ApiErrorType.server,
          'The server is temporarily unavailable.',
          statusCode: statusCode,
        );
      }
      throw ApiException(
        ApiErrorType.server,
        'Unable to complete the $method request to $path.',
        statusCode: error.response?.statusCode,
      );
    } on FormatException catch (error) {
      throw ApiException(
        ApiErrorType.invalidResponse,
        error.message.toString(),
      );
    }
  }

  String _responseMessage(Object? data) {
    if (data is Map) {
      final message = data['message'] ?? data['error'];
      if (message is String && message.trim().isNotEmpty) return message.trim();
    }
    return '';
  }
}

import 'package:dio/dio.dart';

import '../core/constants/app_config.dart';
import '../core/database/app_database.dart';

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
            ),
          );
  final Dio dio;

  Future<bool> isReachable() async {
    if (dio.options.baseUrl.trim().isEmpty) return false;
    try {
      final response = await dio.get<Object?>(AppConfig.healthPath);
      return response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300;
    } on DioException {
      return false;
    }
  }

  Future<Map<String, dynamic>> submit(QueueRequest request) async {
    final response = await dio.post<Object?>(
      AppConfig.requestsPath,
      data: {
        'idempotency_key': request.idempotencyKey,
        'service_category': request.serviceCategory,
        'location': request.location,
        'customer_name': request.customerName,
        'notes': request.notes,
      },
    );
    if (response.data is! Map) {
      throw const FormatException('Malformed queue request response');
    }
    return Map<String, dynamic>.from(response.data! as Map);
  }
}

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';

class ApiClient {
  ApiClient._() {
    dio.interceptors.add(
      InterceptorsWrapper(
        onResponse: (response, handler) {
          // If the server returns a JSON string instead of a decoded map,
          // decode it manually so all repositories get Map<String, dynamic>.
          if (response.data is String) {
            try {
              response.data = jsonDecode(response.data as String);
            } catch (_) {
              // Not JSON — leave as-is.
            }
          }
          handler.next(response);
        },
      ),
    );

    if (kDebugMode) {
      dio.interceptors.add(
        PrettyDioLogger(
          requestHeader: true,
          requestBody: true,
          responseHeader: true,
          responseBody: true,
          error: true,
          compact: false,
        ),
      );
    }
  }

  static final instance = ApiClient._();

  final dio = Dio(
    BaseOptions(
      baseUrl: 'https://otp.chegebeya.com',
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 60),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  );
}

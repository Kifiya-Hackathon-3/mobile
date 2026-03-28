import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';

/// Base URL for the wallet / registration API.
/// Change the IP to match your server.
const kWalletApiBase = 'http://192.168.7.208:8090';

class WalletApiClient {
  WalletApiClient._() {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final hasAuth = options.headers.containsKey('Authorization');
          debugPrint('[WalletAPI] ▶ ${options.method} ${options.uri}');
          debugPrint('[WalletAPI]   auth header present: $hasAuth');
          if (options.data != null) {
            debugPrint('[WalletAPI]   body: ${options.data}');
          }
          handler.next(options);
        },
        onResponse: (response, handler) {
          debugPrint('[WalletAPI] ✔ ${response.statusCode} ${response.requestOptions.uri}');
          if (response.data is String) {
            try {
              response.data = jsonDecode(response.data as String);
            } catch (_) {}
          }
          debugPrint('[WalletAPI]   response: ${response.data}');
          handler.next(response);
        },
        onError: (error, handler) {
          debugPrint('[WalletAPI] ✖ ${error.response?.statusCode} ${error.requestOptions.uri}');
          debugPrint('[WalletAPI]   error type: ${error.type}');
          debugPrint('[WalletAPI]   error message: ${error.message}');
          debugPrint('[WalletAPI]   response body: ${error.response?.data}');
          handler.next(error);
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

  static final instance = WalletApiClient._();

  final dio = Dio(
    BaseOptions(
      baseUrl: kWalletApiBase,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 60),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  );

  /// Set the Bearer token after PKCE login or registration.
  void setToken(String token) {
    debugPrint('[WalletAPI] setToken → ${token.substring(0, token.length.clamp(0, 20))}…');
    dio.options.headers['Authorization'] = 'Bearer $token';
  }

  void clearToken() {
    debugPrint('[WalletAPI] clearToken');
    dio.options.headers.remove('Authorization');
  }
}

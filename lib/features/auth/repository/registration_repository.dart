import 'package:dio/dio.dart';

import '../../../core/network/wallet_api_client.dart';

class RegisteredUser {
  const RegisteredUser({
    required this.id,
    required this.keycloakSub,
    required this.fullName,
    required this.createdAt,
  });
  final String id;
  final String keycloakSub; // used as username for /v1/auth/sso/token
  final String fullName;
  final String createdAt;

  factory RegisteredUser.fromJson(Map<String, dynamic> json) {
    return RegisteredUser(
      id: json['id'] as String? ?? '',
      keycloakSub: json['keycloak_sub'] as String? ?? '',
      fullName: json['full_name'] as String? ?? '',
      createdAt: json['created_at'] as String? ?? '',
    );
  }
}

class RegistrationRepository {
  RegistrationRepository._();
  static final instance = RegistrationRepository._();

  final _dio = WalletApiClient.instance.dio;

  Future<RegisteredUser> register({
    required String fullName,
    required String password,
  }) async {
    final response = await _dio.post(
      '/v1/individuals/register',
      data: {
        'full_name': fullName,
        'password': password,
      },
    );
    final data = response.data as Map<String, dynamic>;
    return RegisteredUser.fromJson(data);
  }

  /// Extracts a clean, human-readable message from a Dio error.
  static String friendlyError(Object e) {
    if (e is DioException) {
      // Try to pull the server's own error message from the response body
      final body = e.response?.data;
      String? serverMsg;
      if (body is Map) {
        serverMsg = (body['error'] ?? body['message'] ?? body['detail'])
            as String?;
      } else if (body is String && body.isNotEmpty) {
        serverMsg = body;
      }

      final status = e.response?.statusCode;
      switch (status) {
        case 400:
          return serverMsg ?? 'Invalid details. Please check your input.';
        case 401:
          return 'Incorrect credentials. Please try again.';
        case 403:
          return 'Access denied.';
        case 404:
          return 'Service not found. Try updating the app.';
        case 409:
          return serverMsg ?? 'An account with these details already exists.';
        case 422:
          return serverMsg ?? 'Validation failed. Check your input.';
        case 500:
        case 502:
        case 503:
          return serverMsg != null
              ? 'Server error: $serverMsg'
              : 'Server error. Please try again later.';
        default:
          if (status != null) {
            return serverMsg ?? 'Request failed (HTTP $status).';
          }
      }

      // Network-level errors
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.sendTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        return 'Connection timed out. Check your network.';
      }
      if (e.type == DioExceptionType.connectionError) {
        return 'Could not reach the server. Check your connection.';
      }
    }

    final raw = e.toString();
    if (raw.contains('SocketException') || raw.contains('Connection refused')) {
      return 'Could not reach the server. Check your connection.';
    }
    return 'Something went wrong. Please try again.';
  }
}

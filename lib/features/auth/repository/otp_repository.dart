import 'dart:convert';

import 'package:uuid/uuid.dart';

import '../../../core/network/api_client.dart';

class OtpRepository {
  OtpRepository._();
  static final instance = OtpRepository._();

  final _dio = ApiClient.instance.dio;
  final _uuid = const Uuid();

  String _serviceRequestId = '';

  Map<String, dynamic> _toMap(dynamic raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is String) return jsonDecode(raw) as Map<String, dynamic>;
    throw Exception('Unexpected response format: $raw');
  }

  /// Sends OTP to the given phone number.
  Future<void> sendOtp(String phoneNumber) async {
    _serviceRequestId = _uuid.v4();
    final response = await _dio.post(
      '/OTP/Managed_Activation',
      data: {
        'serviceRequestId': _serviceRequestId,
        'phoneNumber': phoneNumber,
      },
    );
    final data = _toMap(response.data);
    final status = data['status'];
    if (status != 202 && status != '202') {
      throw Exception(data['message'] ?? 'Failed to send OTP');
    }
  }

  /// Verifies the OTP. Returns true if valid.
  Future<bool> verifyOtp(String phoneNumber, String otp) async {
    final response = await _dio.post(
      '/OTP/Managed_Activation_Verify',
      data: {
        'serviceRequestId': _serviceRequestId,
        'phoneNumber': phoneNumber,
        'otp': otp,
      },
    );
    final data = _toMap(response.data);
    return data['response'] == true || data['response'] == 'true';
  }
}

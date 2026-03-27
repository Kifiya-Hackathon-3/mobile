import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';

class FaydaTransaction {
  const FaydaTransaction({
    required this.transactionId,
    required this.authorizationUrl,
    required this.statusUrl,
  });
  final String transactionId;
  final String authorizationUrl;
  final String statusUrl;
}

class FaydaTransactionStatus {
  const FaydaTransactionStatus({
    required this.transactionId,
    required this.status,
    required this.success,
    this.userInfo,
  });
  final String transactionId;
  final String status; // PENDING | COMPLETED | FAILED | EXPIRED
  final bool? success;
  final Map<String, dynamic>? userInfo;

  bool get isCompleted => status == 'COMPLETED' && success == true;
  bool get isFailed =>
      status == 'FAILED' || status == 'EXPIRED' || success == false;
}

class FaydaRepository {
  FaydaRepository._();
  static final instance = FaydaRepository._();

  static const _apiKey =
      'b295a2ce.exfAzQJBwu97iaK0Xth8jz073HBxUazYUGefDoRwwWA';
  // ignore: unused_field
  static const _redirectUrl = 'https://www.kifiya.com';
  static const _kycBase = 'https://api.middleware.kifiya.et';

  final _dio = ApiClient.instance.dio;

  Options get _kycOptions => Options(
        headers: {
          'x-api-key': _apiKey,
          //'X-Redirect-Url': _redirectUrl,
        },
      );

  Future<FaydaTransaction> initTransaction() async {
    final response = await _dio.post(
      '$_kycBase/api/kyc/fayda/transactions',
      options: _kycOptions,
      data: {},
    );
    final data = _toMap(response.data);
    return FaydaTransaction(
      transactionId: data['transactionId'] as String,
      authorizationUrl: data['authorizationUrl'] as String,
      statusUrl: data['statusUrl'] as String,
    );
  }

  Future<FaydaTransactionStatus> pollStatus(String transactionId) async {
    final response = await _dio.get(
      '$_kycBase/api/kyc/fayda/transactions/status',
      queryParameters: {'transactionId': transactionId},
      options: _kycOptions,
    );
    final data = _toMap(response.data);
    return FaydaTransactionStatus(
      transactionId: data['transactionId'] as String,
      status: data['status'] as String,
      success: data['success'] as bool?,
      userInfo: data['userInfo'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> _toMap(dynamic raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is String) return jsonDecode(raw) as Map<String, dynamic>;
    throw Exception('Unexpected response: $raw');
  }
}

import '../../../core/network/wallet_api_client.dart';

class RegisteredUser {
  const RegisteredUser({
    required this.id,
    required this.fullName,
    required this.createdAt,
  });
  final String id;
  final String fullName;
  final String createdAt;

  factory RegisteredUser.fromJson(Map<String, dynamic> json) {
    return RegisteredUser(
      id: json['id'] as String? ?? '',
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
}

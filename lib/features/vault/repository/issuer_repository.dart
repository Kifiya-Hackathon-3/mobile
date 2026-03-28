import 'package:flutter/foundation.dart';

import '../../../core/models/issuer.dart';
import '../../../core/network/wallet_api_client.dart';
import '../../../core/services/user_storage_service.dart';

class IssuerRepository {
  IssuerRepository._();
  static final instance = IssuerRepository._();

  List<Issuer>? _cache;
  DateTime? _lastFetch;

  static const _cacheDuration = Duration(minutes: 5);

  void clearCache() {
    _cache = null;
    _lastFetch = null;
  }

  /// Ensures the Bearer token is set on the Dio client before any request.
  /// If no token exists in storage, auto-fetches one from /v1/auth/sso
  /// using the stored registration credentials.
  Future<void> _ensureToken() async {
    final existing = WalletApiClient.instance.dio.options.headers['Authorization'];
    debugPrint('[IssuerRepo] _ensureToken — existing header: ${existing != null ? "present" : "null"}');
    if (existing != null) return;

    // Try stored token first
    final stored = await UserStorageService.instance.loadAccessToken();
    debugPrint('[IssuerRepo] token from storage: ${stored == null ? "null" : "present"}');
    if (stored != null) {
      WalletApiClient.instance.setToken(stored);
      return;
    }

    // No token — auto sign-in using stored credentials
    final userId = await UserStorageService.instance.loadRegisteredUserId();
    final password = await UserStorageService.instance.loadCredentialPassword();
    debugPrint('[IssuerRepo] auto sign-in — userId: ${userId ?? "null"}, password: ${password != null ? "present" : "null"}');

    if (userId == null || userId.isEmpty || password == null || password.isEmpty) {
      debugPrint('[IssuerRepo] ⚠ Missing credentials — cannot auto sign-in');
      return;
    }

    try {
      final response = await WalletApiClient.instance.dio.post<dynamic>(
        '/v1/auth/sso/token',
        data: {'username': userId, 'password': password},
      );
      final data = response.data;
      if (data is Map) {
        final token = data['access_token'] as String? ??
            data['token'] as String? ??
            data['jwt'] as String?;
        if (token != null) {
          WalletApiClient.instance.setToken(token);
          await UserStorageService.instance.saveAccessToken(token);
          debugPrint('[IssuerRepo] ✔ auto sign-in successful, token saved');
        }
      }
    } catch (e) {
      debugPrint('[IssuerRepo] ✖ auto sign-in failed: $e');
    }
  }

  Future<List<Issuer>> fetchIssuers() async {
    debugPrint('[IssuerRepo] fetchIssuers called');
    await _ensureToken();
    final response = await WalletApiClient.instance.dio.get<dynamic>('/v1/issuers');
    final data = response.data as List<dynamic>;
    final issuers = data
        .map((e) => Issuer.fromJson(e as Map<String, dynamic>))
        .toList();
    _cache = issuers;
    _lastFetch = DateTime.now();
    return issuers;
  }

  Future<List<Issuer>> getIssuers({bool forceRefresh = false}) async {
    final cacheValid = _cache != null &&
        _lastFetch != null &&
        DateTime.now().difference(_lastFetch!) < _cacheDuration;

    if (!forceRefresh && cacheValid) {
      return _cache!;
    }
    return fetchIssuers();
  }
}

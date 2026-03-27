import 'package:flutter_appauth/flutter_appauth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../network/wallet_api_client.dart';

const _keyAccessToken = 'access_token';
const _keyRefreshToken = 'refresh_token';

/// PKCE OAuth2 service — talks to the wallet API's SSO endpoint.
class AuthService {
  AuthService._();
  static final instance = AuthService._();

  static const _clientId = 'wallet-app';
  static const _redirectUri = 'myapp://auth/callback';
  // The wallet API exposes its own SSO endpoint which wraps Keycloak
  static const _issuer = '$kWalletApiBase/v1/auth/sso';
  static const _scopes = ['openid', 'profile', 'email'];

  final _appAuth = const FlutterAppAuth();
  final _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  String? _accessToken;
  String? get accessToken => _accessToken;
  bool get isLoggedIn => _accessToken != null;

  /// PKCE login — opens the browser, returns access token.
  Future<String?> loginWithPkce() async {
    final result = await _appAuth.authorizeAndExchangeCode(
      AuthorizationTokenRequest(
        _clientId,
        _redirectUri,
        issuer: _issuer,
        scopes: _scopes,
        promptValues: ['login'],
        additionalParameters: {},
      ),
    );

    // ignore: unnecessary_null_comparison
    if (result != null) {
      _accessToken = result.accessToken;
      await _storage.write(key: _keyAccessToken, value: _accessToken);
      if (result.refreshToken != null) {
        await _storage.write(key: _keyRefreshToken, value: result.refreshToken);
      }
      WalletApiClient.instance.setToken(_accessToken!);
    }
    return _accessToken;
  }

  /// Load saved token from secure storage (called on app start).
  Future<void> loadSavedToken() async {
    _accessToken = await _storage.read(key: _keyAccessToken);
    if (_accessToken != null) {
      WalletApiClient.instance.setToken(_accessToken!);
    }
  }

  Future<void> logout() async {
    _accessToken = null;
    await _storage.delete(key: _keyAccessToken);
    await _storage.delete(key: _keyRefreshToken);
    WalletApiClient.instance.clearToken();
  }
}

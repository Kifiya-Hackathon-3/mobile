import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/fayda_user_info.dart';

/// Encrypted local storage for user identity data.
class UserStorageService {
  UserStorageService._();
  static final instance = UserStorageService._();

  static const _keyUserInfo = 'fayda_user_info';
  static const _keyRegisteredUserId = 'registered_user_id';
  static const _keyRegisteredPhone = 'registered_phone';

  final _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  Future<void> saveUserInfo(FaydaUserInfo info) async {
    await _storage.write(key: _keyUserInfo, value: info.toJsonString());
  }

  Future<FaydaUserInfo?> loadUserInfo() async {
    final raw = await _storage.read(key: _keyUserInfo);
    if (raw == null) return null;
    return FaydaUserInfo.fromJsonString(raw);
  }

  Future<bool> hasUserInfo() async {
    final raw = await _storage.read(key: _keyUserInfo);
    return raw != null;
  }

  Future<void> clearUserInfo() async {
    await _storage.delete(key: _keyUserInfo);
  }

  Future<void> saveRegisteredUserId(String id) async {
    await _storage.write(key: _keyRegisteredUserId, value: id);
  }

  Future<String?> loadRegisteredUserId() async {
    return _storage.read(key: _keyRegisteredUserId);
  }

  Future<void> saveRegisteredPhone(String phone) async {
    await _storage.write(key: _keyRegisteredPhone, value: phone);
  }

  Future<String?> loadRegisteredPhone() async {
    return _storage.read(key: _keyRegisteredPhone);
  }

  Future<void> clearAll() async {
    await _storage.deleteAll();
  }
}

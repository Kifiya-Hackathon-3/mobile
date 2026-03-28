import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/vault_credential.dart';

class CredentialStorageService {
  CredentialStorageService._();
  static final instance = CredentialStorageService._();

  static const _key = 'vault_credentials';

  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  Future<void> saveAll(List<VaultCredential> credentials) async {
    final jsonList = credentials.map((c) => c.toJson()).toList();
    await _storage.write(key: _key, value: jsonEncode(jsonList));
  }

  Future<List<VaultCredential>> loadAll() async {
    final raw = await _storage.read(key: _key);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => VaultCredential.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> add(VaultCredential credential) async {
    final all = await loadAll();
    all.add(credential);
    await saveAll(all);
  }

  Future<void> delete(String id) async {
    final all = await loadAll();
    all.removeWhere((c) => c.id == id);
    await saveAll(all);
  }
}

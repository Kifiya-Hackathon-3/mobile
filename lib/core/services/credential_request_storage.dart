import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/credential_request.dart';

class CredentialRequestStorage {
  CredentialRequestStorage._();
  static final instance = CredentialRequestStorage._();

  static const _key = 'credential_requests';

  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  Future<void> saveAll(List<CredentialRequest> requests) async {
    final jsonList = requests.map((r) => r.toJson()).toList();
    await _storage.write(key: _key, value: jsonEncode(jsonList));
  }

  Future<List<CredentialRequest>> loadAll() async {
    final raw = await _storage.read(key: _key);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => CredentialRequest.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> add(CredentialRequest request) async {
    final all = await loadAll();
    all.add(request);
    await saveAll(all);
  }
}

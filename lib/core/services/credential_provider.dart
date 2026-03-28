import 'package:flutter/foundation.dart';

import '../models/vault_credential.dart';
import 'credential_storage_service.dart';

/// Singleton ChangeNotifier that holds the loaded credentials.
class CredentialProvider extends ChangeNotifier {
  CredentialProvider._();
  static final instance = CredentialProvider._();

  final List<VaultCredential> _credentials = [];
  List<VaultCredential> get credentials => List.unmodifiable(_credentials);

  Future<void> load() async {
    final loaded = await CredentialStorageService.instance.loadAll();
    _credentials
      ..clear()
      ..addAll(loaded);
    notifyListeners();
  }

  Future<void> add(VaultCredential c) async {
    await CredentialStorageService.instance.add(c);
    _credentials.add(c);
    notifyListeners();
  }

  Future<void> delete(String id) async {
    await CredentialStorageService.instance.delete(id);
    _credentials.removeWhere((c) => c.id == id);
    notifyListeners();
  }
}

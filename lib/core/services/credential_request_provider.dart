import 'package:flutter/foundation.dart';

import '../models/credential_request.dart';
import 'credential_request_storage.dart';

class CredentialRequestProvider extends ChangeNotifier {
  CredentialRequestProvider._();
  static final instance = CredentialRequestProvider._();

  final List<CredentialRequest> _requests = [];
  List<CredentialRequest> get requests => List.unmodifiable(_requests);

  Future<void> load() async {
    final loaded = await CredentialRequestStorage.instance.loadAll();
    _requests
      ..clear()
      ..addAll(loaded);
    notifyListeners();
  }

  Future<void> add(CredentialRequest request) async {
    await CredentialRequestStorage.instance.add(request);
    _requests.add(request);
    notifyListeners();
  }

  Future<void> updateStatus(String id, String newStatus, {DateTime? reviewedAt}) async {
    final idx = _requests.indexWhere((r) => r.id == id);
    if (idx == -1) return;
    final r = _requests[idx];
    r.status = newStatus;
    r.reviewedAt = reviewedAt;
    if (newStatus.toLowerCase() == 'approved' && r.approvedAt == null) {
      r.approvedAt = DateTime.now();
    }
    await CredentialRequestStorage.instance.saveAll(_requests);
    notifyListeners();
  }
}

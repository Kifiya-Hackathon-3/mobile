import 'dart:async';

import 'package:flutter/foundation.dart';

import '../repository/fayda_repository.dart';
import '../../../core/models/fayda_user_info.dart';
import '../../../core/services/user_storage_service.dart';

enum FaydaKycStatus {
  idle,
  initiating,
  waitingForAuth, // WebView open, polling
  polling,
  completed,
  failed,
}

class FaydaKycViewModel extends ChangeNotifier {
  final _repo = FaydaRepository.instance;
  final _storage = UserStorageService.instance;

  FaydaKycStatus _status = FaydaKycStatus.idle;
  FaydaKycStatus get status => _status;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  FaydaTransaction? _transaction;
  FaydaTransaction? get transaction => _transaction;

  FaydaUserInfo? _userInfo;
  FaydaUserInfo? get userInfo => _userInfo;

  Timer? _pollTimer;

  /// Step 1: call the API to get the authorization URL, then open WebView.
  Future<void> initTransaction() async {
    _status = FaydaKycStatus.initiating;
    _errorMessage = null;
    notifyListeners();

    try {
      _transaction = await _repo.initTransaction();
      _status = FaydaKycStatus.waitingForAuth;
      notifyListeners();
    } catch (e) {
      _status = FaydaKycStatus.failed;
      _errorMessage = 'Could not start identity verification: $e';
      notifyListeners();
    }
  }

  /// Step 2: called once the WebView is open — start polling every 10s.
  void startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 10), (_) => _poll());
    // Poll immediately too
    _poll();
  }

  Future<void> _poll() async {
    final txId = _transaction?.transactionId;
    if (txId == null) return;

    _status = FaydaKycStatus.polling;
    notifyListeners();

    try {
      final result = await _repo.pollStatus(txId);

      if (result.isCompleted && result.userInfo != null) {
        _pollTimer?.cancel();
        final info = FaydaUserInfo.fromJson(result.userInfo!);
        await _storage.saveUserInfo(info);
        _userInfo = info;
        _status = FaydaKycStatus.completed;
        notifyListeners();
      } else if (result.isFailed) {
        _pollTimer?.cancel();
        _status = FaydaKycStatus.failed;
        _errorMessage = 'Identity verification failed or expired.';
        notifyListeners();
      } else {
        // Still PENDING — stay in waitingForAuth
        _status = FaydaKycStatus.waitingForAuth;
        notifyListeners();
      }
    } catch (_) {
      // Network hiccup during polling — keep trying
      _status = FaydaKycStatus.waitingForAuth;
      notifyListeners();
    }
  }

  void reset() {
    _pollTimer?.cancel();
    _status = FaydaKycStatus.idle;
    _errorMessage = null;
    _transaction = null;
    _userInfo = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }
}

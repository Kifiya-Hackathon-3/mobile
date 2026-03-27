import 'package:flutter/foundation.dart';

import '../models/fayda_user_info.dart';
import 'user_storage_service.dart';

/// Singleton ChangeNotifier that holds the loaded user info.
/// Call [load] once at app start (or after onboarding completes).
class UserProvider extends ChangeNotifier {
  UserProvider._();
  static final instance = UserProvider._();

  FaydaUserInfo? _userInfo;
  FaydaUserInfo? get userInfo => _userInfo;
  bool get hasIdentity => _userInfo != null;

  Future<void> load() async {
    _userInfo = await UserStorageService.instance.loadUserInfo();
    notifyListeners();
  }

  void set(FaydaUserInfo info) {
    _userInfo = info;
    notifyListeners();
  }

  Future<void> clear() async {
    await UserStorageService.instance.clearUserInfo();
    _userInfo = null;
    notifyListeners();
  }
}

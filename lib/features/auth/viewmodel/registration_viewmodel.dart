import 'package:flutter/foundation.dart';

import '../repository/registration_repository.dart';

enum RegistrationStatus { idle, loading, success, error }

class RegistrationViewModel extends ChangeNotifier {
  final _repo = RegistrationRepository.instance;

  RegistrationStatus _status = RegistrationStatus.idle;
  RegistrationStatus get status => _status;

  RegisteredUser? _user;
  RegisteredUser? get user => _user;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  Future<void> register({
    required String fullName,
    required String password,
  }) async {
    _status = RegistrationStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      _user = await _repo.register(fullName: fullName, password: password);
      _status = RegistrationStatus.success;
    } catch (e) {
      _status = RegistrationStatus.error;
      _errorMessage = RegistrationRepository.friendlyError(e);
    }
    notifyListeners();
  }

  void reset() {
    _status = RegistrationStatus.idle;
    _user = null;
    _errorMessage = null;
    notifyListeners();
  }
}

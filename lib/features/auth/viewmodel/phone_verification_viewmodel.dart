import 'package:flutter/foundation.dart';

import '../repository/otp_repository.dart';

enum OtpStatus { idle, sendingOtp, otpSent, verifying, verified, error }

class PhoneVerificationViewModel extends ChangeNotifier {
  final _repo = OtpRepository.instance;

  OtpStatus _status = OtpStatus.idle;
  OtpStatus get status => _status;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  Future<void> sendOtp(String phoneNumber) async {
    _status = OtpStatus.sendingOtp;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repo.sendOtp(phoneNumber);
      _status = OtpStatus.otpSent;
    } catch (e) {
      _status = OtpStatus.error;
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    }
    notifyListeners();
  }

  Future<void> verifyOtp(String phoneNumber, String otp) async {
    _status = OtpStatus.verifying;
    _errorMessage = null;
    notifyListeners();

    try {
      final valid = await _repo.verifyOtp(phoneNumber, otp);
      if (valid) {
        _status = OtpStatus.verified;
      } else {
        _status = OtpStatus.error;
        _errorMessage = 'Invalid code. Please try again.';
      }
    } catch (e) {
      _status = OtpStatus.error;
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    }
    notifyListeners();
  }

  void reset() {
    _status = OtpStatus.idle;
    _errorMessage = null;
    notifyListeners();
  }
}

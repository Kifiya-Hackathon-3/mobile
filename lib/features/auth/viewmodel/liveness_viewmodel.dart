import 'package:flutter/foundation.dart';

enum LivenessStatus { idle, running, passed, failed, skipped }

class LivenessResult {
  const LivenessResult({
    required this.status,
    this.score,
    this.sessionId,
    this.subjectId,
    this.message,
  });
  final String status; // PASSED | FAILED
  final String? score;
  final String? sessionId;
  final String? subjectId;
  final String? message;

  bool get passed => status == 'PASSED';

  factory LivenessResult.fromUri(Uri uri) {
    return LivenessResult(
      status: uri.queryParameters['status'] ?? 'FAILED',
      score: uri.queryParameters['score'],
      sessionId: uri.queryParameters['session_id'],
      subjectId: uri.queryParameters['subject_id'],
      message: uri.queryParameters['message'],
    );
  }

  factory LivenessResult.fromPayload(Map<String, dynamic> payload) {
    return LivenessResult(
      status: payload['status'] as String? ?? 'FAILED',
      score: payload['score']?.toString(),
      sessionId: payload['session_id'] as String?,
      subjectId: payload['subject_id'] as String?,
      message: payload['message'] as String?,
    );
  }
}

class LivenessViewModel extends ChangeNotifier {
  LivenessStatus _status = LivenessStatus.idle;
  LivenessStatus get status => _status;

  LivenessResult? _result;
  LivenessResult? get result => _result;

  void setRunning() {
    _status = LivenessStatus.running;
    _result = null;
    notifyListeners();
  }

  void handleResult(LivenessResult result) {
    _result = result;
    _status = result.passed ? LivenessStatus.passed : LivenessStatus.failed;
    notifyListeners();
  }

  void skip() {
    _status = LivenessStatus.skipped;
    _result = null;
    notifyListeners();
  }

  void reset() {
    _status = LivenessStatus.idle;
    _result = null;
    notifyListeners();
  }
}

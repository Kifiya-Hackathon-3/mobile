import 'dart:convert';

class CredentialRequest {
  CredentialRequest({
    required this.id,
    required this.subjectId,
    required this.type,
    required this.claims,
    required this.targetIssuerId,
    required this.targetIssuerName,
    required this.status,
    required this.createdAt,
    this.submittedAt,
    this.reviewedAt,
    required this.credentialNames,
    this.approvedAt,
  });

  final String id;
  final String subjectId;
  final String type;
  final Map<String, dynamic> claims;
  final String targetIssuerId;
  final String targetIssuerName;
  String status;
  final DateTime createdAt;
  DateTime? submittedAt;
  DateTime? reviewedAt;
  DateTime? approvedAt;
  final List<String> credentialNames;

  Map<String, dynamic> toJson() => {
    'id': id,
    'subjectId': subjectId,
    'type': type,
    'claims': claims,
    'targetIssuerId': targetIssuerId,
    'targetIssuerName': targetIssuerName,
    'status': status,
    'createdAt': createdAt.toIso8601String(),
    'submittedAt': submittedAt?.toIso8601String(),
    'reviewedAt': reviewedAt?.toIso8601String(),
    'approvedAt': approvedAt?.toIso8601String(),
    'credentialNames': credentialNames,
  };

  factory CredentialRequest.fromJson(Map<String, dynamic> j) => CredentialRequest(
    id: j['id'] as String,
    subjectId: j['subjectId'] as String,
    type: j['type'] as String,
    claims: (j['claims'] as Map<String, dynamic>?) ?? {},
    targetIssuerId: j['targetIssuerId'] as String,
    targetIssuerName: j['targetIssuerName'] as String,
    status: j['status'] as String,
    createdAt: DateTime.parse(j['createdAt'] as String),
    submittedAt: j['submittedAt'] != null ? DateTime.parse(j['submittedAt'] as String) : null,
    reviewedAt: j['reviewedAt'] != null ? DateTime.parse(j['reviewedAt'] as String) : null,
    approvedAt: j['approvedAt'] != null ? DateTime.parse(j['approvedAt'] as String) : null,
    credentialNames: (j['credentialNames'] as List<dynamic>).map((e) => e as String).toList(),
  );

  String toJsonString() => jsonEncode(toJson());
}

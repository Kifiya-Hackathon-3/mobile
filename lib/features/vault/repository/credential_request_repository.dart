import 'package:dio/dio.dart';

import '../../../core/models/credential_request.dart';
import '../../../core/models/vault_credential.dart';
import '../../../core/network/wallet_api_client.dart';
import '../../../core/services/user_storage_service.dart';
import '../../auth/repository/registration_repository.dart';

class CredentialRequestRepository {
  CredentialRequestRepository._();
  static final instance = CredentialRequestRepository._();

  Map<String, dynamic> buildClaims(List<VaultCredential> credentials) {
    final claims = <String, dynamic>{};
    for (final c in credentials) {
      final key = c.name
          .toLowerCase()
          .replaceAll(RegExp(r'\s+'), '_')
          .replaceAll(RegExp(r'[^a-z0-9_]'), '');

      // Always include the full credential metadata
      final entry = <String, dynamic>{
        'name': c.name,
        'description': c.description,
        if (c.note?.isNotEmpty == true) 'note': c.note,
      };

      // Include artifact under its own key
      if (c.artifactType == 'image' && c.artifactData != null) {
        entry['image'] = 'data:image/jpeg;base64,${c.artifactData}';
      } else if (c.artifactType == 'token' && c.artifactData != null) {
        entry['token'] = c.artifactData;
      }

      claims[key] = entry;
    }
    return claims;
  }

  Future<CredentialRequest> createAndSubmit({
    required String targetIssuerId,
    required String targetIssuerName,
    required List<VaultCredential> credentials,
    required String type,
  }) async {
    // subject_id must be the Keycloak sub (SSO identity), not the wallet id
    final subjectId = await UserStorageService.instance.loadRegisteredUserId() ?? '';
    final claims = buildClaims(credentials);

    late Map<String, dynamic> draftData;
    try {
      final response = await WalletApiClient.instance.dio.post<dynamic>(
        '/v1/credentials/requests',
        data: {
          'subject_id': subjectId,
          'type': type,
          'claims': claims,
          'target_issuer_id': targetIssuerId,
        },
      );
      draftData = response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw Exception(RegistrationRepository.friendlyError(e));
    }

    final draftId = draftData['id'] as String;

    late Map<String, dynamic> submitData;
    try {
      final response = await WalletApiClient.instance.dio.post<dynamic>(
        '/v1/credentials/requests/$draftId/submit',
      );
      submitData = response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw Exception(RegistrationRepository.friendlyError(e));
    }

    return CredentialRequest(
      id: draftId,
      subjectId: subjectId,
      type: type,
      claims: claims,
      targetIssuerId: targetIssuerId,
      targetIssuerName: targetIssuerName,
      status: submitData['status'] as String? ?? draftData['status'] as String? ?? 'submitted',
      createdAt: DateTime.now(),
      submittedAt: submitData['submitted_at'] != null
          ? DateTime.tryParse(submitData['submitted_at'] as String)
          : DateTime.now(),
      credentialNames: credentials.map((c) => c.name).toList(),
    );
  }

  /// Fetches latest status for a single request from the API.
  /// Returns a map with 'status' and optionally 'reviewed_at'.
  Future<Map<String, dynamic>?> fetchStatus(String requestId) async {
    try {
      final response = await WalletApiClient.instance.dio.get<dynamic>(
        '/v1/credentials/requests/$requestId',
      );
      return response.data as Map<String, dynamic>?;
    } on DioException {
      return null; // non-fatal — silently skip
    }
  }
}

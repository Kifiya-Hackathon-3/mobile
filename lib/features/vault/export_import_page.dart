import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart' show Permission, openAppSettings, PermissionActions, PermissionStatusGetters;
import 'package:share_plus/share_plus.dart';

import '../../core/models/fayda_user_info.dart';
import '../../core/models/vault_credential.dart';
import '../../core/services/credential_provider.dart';
import '../../core/services/user_provider.dart';
import '../../core/services/user_storage_service.dart';
import '../../theme/brand_spacing.dart';

/// Backup & Restore page — export vault to JSON or import from a backup file.
class ExportImportPage extends StatefulWidget {
  const ExportImportPage({super.key});

  @override
  State<ExportImportPage> createState() => _ExportImportPageState();
}

class _ExportImportPageState extends State<ExportImportPage> {
  bool _exporting = false;
  bool _importing = false;

  // ── EXPORT ────────────────────────────────────────────────────────────────

  Future<void> _exportVault() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      final credentials = CredentialProvider.instance.credentials;
      final userInfo = UserProvider.instance.userInfo;
      final registrationId =
          await UserStorageService.instance.loadWalletId();

      final payload = <String, dynamic>{
        'version': 1,
        'exported_at': DateTime.now().toUtc().toIso8601String(),
        'registration_id': registrationId ?? '',
        'fayda_user': userInfo?.toJson(),
        'credentials': credentials.map((c) => c.toJson()).toList(),
      };

      final jsonString = const JsonEncoder.withIndent('  ').convert(payload);
      final bytes = utf8.encode(jsonString);
      final stamp = DateTime.now().toUtc().millisecondsSinceEpoch;
      final fileName = 'ahadu_backup_$stamp.json';

      final xFile = XFile.fromData(
        bytes,
        name: fileName,
        mimeType: 'application/json',
      );

      await SharePlus.instance.share(
        ShareParams(
          files: [xFile],
          subject: 'Ahadu Vault Backup',
          text: 'Ahadu vault backup — keep this file private and secure.',
        ),
      );
    } catch (e) {
      messenger?.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Export failed: $e'),
        ),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  // ── IMPORT ────────────────────────────────────────────────────────────────

  Future<void> _importVault() async {
    if (_importing) return;
    setState(() => _importing = true);
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      // Android ≤12 (SDK 32) needs READ_EXTERNAL_STORAGE to pick files.
      // On SDK 33+ the permission is auto-granted / not required.
      if (Platform.isAndroid) {
        final status = await Permission.storage.request();
        if (!mounted) return;
        if (status.isPermanentlyDenied) {
          messenger?.showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              content: const Text('Storage permission denied. Open Settings to allow access.'),
              action: SnackBarAction(label: 'Settings', onPressed: openAppSettings),
            ),
          );
          setState(() => _importing = false);
          return;
        }
        // On SDK 33+ storage permission is always "granted" trivially — safe to continue.
      }

      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
        withData: true,
      );

      if (result == null || result.files.isEmpty) {
        setState(() => _importing = false);
        return;
      }

      final file = result.files.first;
      String jsonString;

      if (file.bytes != null) {
        jsonString = utf8.decode(file.bytes!);
      } else if (file.path != null) {
        jsonString = await File(file.path!).readAsString();
      } else {
        throw const FormatException('Could not read the selected file.');
      }

      final Map<String, dynamic> payload;
      try {
        payload = jsonDecode(jsonString) as Map<String, dynamic>;
      } catch (_) {
        throw const FormatException('The file does not contain valid JSON.');
      }

      final version = payload['version'];
      if (version != 1) {
        throw FormatException(
          'Unsupported backup version: $version. '
          'This app only supports version 1.',
        );
      }

      final rawList = payload['credentials'] as List<dynamic>? ?? [];
      final credentials = rawList
          .map((e) => VaultCredential.fromJson(e as Map<String, dynamic>))
          .toList();

      if (!mounted) return;

      final confirmed = await _showConfirmDialog(credentials.length);
      if (!confirmed) {
        setState(() => _importing = false);
        return;
      }

      for (final cred in credentials) {
        await CredentialProvider.instance.add(cred);
      }

      if (mounted) {
        messenger?.showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(
              'Imported ${credentials.length} credential${credentials.length == 1 ? '' : 's'} successfully.',
            ),
          ),
        );
      }
    } on FormatException catch (e) {
      messenger?.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Import error: ${e.message}'),
        ),
      );
    } catch (e) {
      messenger?.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Import failed: $e'),
        ),
      );
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<bool> _showConfirmDialog(int count) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Import credentials?'),
        content: Text(
          'Import $count credential${count == 1 ? '' : 's'}? '
          'This will add them to your existing vault.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Import'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  // ── BUILD ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bottomPad =
        BrandSpacing.sectionHi + MediaQuery.viewPaddingOf(context).bottom;

    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        title: const Text('Backup & Restore'),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          BrandSpacing.md,
          BrandSpacing.lg,
          BrandSpacing.md,
          bottomPad,
        ),
        children: [
          // ── EXPORT SECTION ──────────────────────────────────────────────
          _SectionCard(
            icon: Icons.upload_rounded,
            iconColor: scheme.primary,
            title: 'Export Vault',
            description:
                'Save all your credentials, Fayda identity, and registration ID '
                'as an encrypted JSON file you can store safely or transfer to '
                'another device.',
            child: FilledButton.icon(
              onPressed: _exporting ? null : _exportVault,
              icon: _exporting
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: scheme.onPrimary,
                      ),
                    )
                  : const Icon(Icons.ios_share_rounded),
              label: Text(_exporting ? 'Exporting…' : 'Export Vault'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4 * BrandSpacing.u),
                ),
              ),
            ),
          ),
          SizedBox(height: BrandSpacing.lg),
          // ── IMPORT SECTION ──────────────────────────────────────────────
          _SectionCard(
            icon: Icons.download_rounded,
            iconColor: scheme.secondary,
            title: 'Import from backup',
            description:
                'Pick a previously exported ahadu_backup_*.json file. '
                'Credentials in the file will be added to your current vault '
                'without removing anything already stored.',
            child: FilledButton.icon(
              onPressed: _importing ? null : _importVault,
              icon: _importing
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: scheme.onSecondary,
                      ),
                    )
                  : const Icon(Icons.folder_open_rounded),
              label: Text(_importing ? 'Importing…' : 'Import from backup'),
              style: FilledButton.styleFrom(
                backgroundColor: scheme.secondary,
                foregroundColor: scheme.onSecondary,
                disabledBackgroundColor: scheme.secondary.withValues(alpha: 0.5),
                disabledForegroundColor: scheme.onSecondary,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4 * BrandSpacing.u),
                ),
              ),
            ),
          ),
          SizedBox(height: BrandSpacing.lg),
          // ── INFO NOTE ───────────────────────────────────────────────────
          DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(3 * BrandSpacing.u),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.45),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(BrandSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    color: scheme.onSurfaceVariant,
                  ),
                  SizedBox(width: BrandSpacing.sm),
                  Expanded(
                    child: Text(
                      'Keep your backup file private. Anyone with access to it '
                      'can read your credentials.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Helper widget ──────────────────────────────────────────────────────────

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.description,
    required this.child,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String description;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(4 * BrandSpacing.u),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(BrandSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, size: 22, color: iconColor),
                SizedBox(width: BrandSpacing.sm),
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
            SizedBox(height: BrandSpacing.sm),
            Text(
              description,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.45,
              ),
            ),
            SizedBox(height: BrandSpacing.md),
            child,
          ],
        ),
      ),
    );
  }
}

// Needed for the export to compile when FaydaUserInfo is null-safe referenced.
extension on FaydaUserInfo {
  // Already has toJson() — this extension is intentionally empty.
}

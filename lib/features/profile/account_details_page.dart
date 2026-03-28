import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../settings/widgets/settings_section.dart';
import '../../core/services/user_provider.dart';
import '../../core/services/user_storage_service.dart';
import '../../theme/brand_spacing.dart';

/// Account details: real data from UserProvider / UserStorageService.
class AccountDetailsPage extends StatefulWidget {
  const AccountDetailsPage({super.key});

  @override
  State<AccountDetailsPage> createState() => _AccountDetailsPageState();
}

class _AccountDetailsPageState extends State<AccountDetailsPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;

  String? _registrationId;
  bool _exportingRecovery = false;
  bool _loadingExtra = true;

  @override
  void initState() {
    super.initState();
    final userInfo = UserProvider.instance.userInfo;
    _nameController = TextEditingController(text: userInfo?.nameEn ?? '');
    _emailController = TextEditingController(text: userInfo?.email ?? '');
    _phoneController = TextEditingController();
    _loadExtraData();
  }

  Future<void> _loadExtraData() async {
    final phone = await UserStorageService.instance.loadRegisteredPhone();
    final regId = await UserStorageService.instance.loadWalletId();
    if (mounted) {
      setState(() {
        _phoneController.text = phone ?? '';
        _registrationId = regId;
        _loadingExtra = false;
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    HapticFeedback.lightImpact();
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(
          'Saved for this session. Sync with your account when you connect a backend.',
        ),
      ),
    );
  }

  String _recoveryFileBody() {
    final now = DateTime.now().toUtc().toIso8601String();
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    return '''
AHADU ACCOUNT RECOVERY FILE (DEMO)
==================================
Generated (UTC): $now
Display name: $name
Email on file: $email

IMPORTANT
---------
This is a dummy plaintext export for UI testing only.
A real recovery file would use strong encryption and would NOT store
secrets in readable form.

Demo recovery reference: AHD-DEMO-7f3c9a2b4e1d

Store any real recovery material offline in a safe place.
Do not email or upload unencrypted recovery data.
''';
  }

  Future<void> _createRecoveryFile() async {
    if (_exportingRecovery) return;
    HapticFeedback.lightImpact();
    setState(() => _exportingRecovery = true);
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      final stamp = DateTime.now().toUtc().millisecondsSinceEpoch;
      final fileName = 'ahadu_recovery_$stamp.txt';
      final bytes = Uint8List.fromList(utf8.encode(_recoveryFileBody()));
      final xFile = XFile.fromData(
        bytes,
        name: fileName,
        mimeType: 'text/plain',
      );
      await SharePlus.instance.share(
        ShareParams(
          files: [xFile],
          text: 'Ahadu recovery file — keep private and offline. (Demo content.)',
          subject: 'Ahadu recovery file',
        ),
      );
    } catch (e) {
      messenger?.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Could not create recovery file: $e'),
        ),
      );
    } finally {
      if (mounted) setState(() => _exportingRecovery = false);
    }
  }

  void _comingSoon(String label) {
    HapticFeedback.selectionClick();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('$label — coming soon.'),
      ),
    );
  }

  void _copyToClipboard(String value, String label) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('$label copied to clipboard.'),
      ),
    );
  }


  InputDecoration _fieldDecoration(
    BuildContext context,
    String label, {
    String? hint,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4 * BrandSpacing.u),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4 * BrandSpacing.u),
        borderSide: BorderSide(
          color: scheme.outlineVariant.withValues(alpha: 0.65),
        ),
      ),
    );
  }

  Widget _readOnlyRow(
    BuildContext context, {
    required String label,
    required String value,
    bool copyable = false,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: BrandSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value.isEmpty ? '—' : value,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (copyable && value.isNotEmpty)
            IconButton(
              tooltip: 'Copy $label',
              icon: const Icon(Icons.copy_rounded, size: 18),
              onPressed: () => _copyToClipboard(value, label),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bottomPad =
        BrandSpacing.sectionHi + MediaQuery.viewPaddingOf(context).bottom;

    return ListenableBuilder(
      listenable: UserProvider.instance,
      builder: (context, _) {
        final userInfo = UserProvider.instance.userInfo;

        return Scaffold(
          resizeToAvoidBottomInset: true,
          appBar: AppBar(
            title: const Text('Account details'),
            actions: [
              TextButton(
                onPressed: _save,
                child: Text(
                  'Save',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          body: _loadingExtra
              ? const Center(child: CircularProgressIndicator())
              : Form(
                  key: _formKey,
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      BrandSpacing.md,
                      BrandSpacing.md,
                      BrandSpacing.md,
                      bottomPad,
                    ),
                    children: [
                      // ── PROFILE PHOTO ────────────────────────────────────
                      SettingsSection(
                        title: 'Profile photo',
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 40,
                              backgroundColor:
                                  scheme.secondaryContainer.withValues(
                                    alpha: 0.85,
                                  ),
                              child: Icon(
                                Icons.person_rounded,
                                size: 44,
                                color: scheme.onSecondaryContainer,
                              ),
                            ),
                            SizedBox(width: BrandSpacing.lg),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Visible on shares and verification requests.',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                      height: 1.4,
                                    ),
                                  ),
                                  SizedBox(height: BrandSpacing.sm),
                                  TextButton.icon(
                                    onPressed: () =>
                                        _comingSoon('Change photo'),
                                    icon: const Icon(
                                      Icons.photo_camera_outlined,
                                      size: 20,
                                    ),
                                    label: const Text('Change photo'),
                                    style: TextButton.styleFrom(
                                      foregroundColor: scheme.primary,
                                      padding: EdgeInsets.zero,
                                      visualDensity: VisualDensity.compact,
                                      alignment: Alignment.centerLeft,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: BrandSpacing.sectionLo),

                      // ── WALLET ID ─────────────────────────────────────────
                      if (_registrationId != null) ...[
                        SettingsSection(
                          title: 'Wallet ID',
                          child: _readOnlyRow(
                            context,
                            label: 'Registration ID',
                            value: _registrationId!,
                            copyable: true,
                          ),
                        ),
                        SizedBox(height: BrandSpacing.sectionLo),
                      ],

                      // ── BASIC INFO ────────────────────────────────────────
                      SettingsSection(
                        title: 'Basic info',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'This name and email are shown to you and may be used for account recovery.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                                height: 1.45,
                              ),
                            ),
                            SizedBox(height: BrandSpacing.lg),
                            TextFormField(
                              controller: _nameController,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              decoration:
                                  _fieldDecoration(context, 'Display name'),
                              validator: (v) {
                                if (v == null || v.trim().isEmpty) {
                                  return 'Enter a display name';
                                }
                                return null;
                              },
                            ),
                            SizedBox(height: BrandSpacing.md),
                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              autocorrect: false,
                              textInputAction: TextInputAction.next,
                              decoration: _fieldDecoration(
                                context,
                                'Email',
                                hint: 'you@example.com',
                              ),
                              validator: (v) {
                                if (v == null || v.trim().isEmpty) {
                                  return 'Enter an email';
                                }
                                final s = v.trim();
                                if (!s.contains('@') || !s.contains('.')) {
                                  return 'Enter a valid email';
                                }
                                return null;
                              },
                            ),
                            SizedBox(height: BrandSpacing.md),
                            TextFormField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.done,
                              decoration: _fieldDecoration(
                                context,
                                'Phone',
                                hint: '+251 9X XXX XXXX',
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: BrandSpacing.sectionLo),

                      // ── FAYDA DETAILS ─────────────────────────────────────
                      if (userInfo != null) ...[
                        SettingsSection(
                          title: 'Fayda identity',
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _readOnlyRow(
                                context,
                                label: 'Sub ID',
                                value: userInfo.sub,
                                copyable: true,
                              ),
                              if (userInfo.nameAm.isNotEmpty)
                                _readOnlyRow(
                                  context,
                                  label: 'Full name (Amharic)',
                                  value: userInfo.nameAm,
                                ),
                              _readOnlyRow(
                                context,
                                label: 'Birthdate',
                                value: userInfo.birthdate,
                              ),
                              _readOnlyRow(
                                context,
                                label: 'Gender',
                                value: userInfo.genderEn,
                              ),
                              _readOnlyRow(
                                context,
                                label: 'Nationality',
                                value: userInfo.nationalityEn,
                              ),
                              Divider(
                                height: BrandSpacing.lg,
                                color: scheme.outlineVariant.withValues(
                                  alpha: 0.35,
                                ),
                              ),
                              _readOnlyRow(
                                context,
                                label: 'Region',
                                value: userInfo.regionEn,
                              ),
                              _readOnlyRow(
                                context,
                                label: 'Zone',
                                value: userInfo.zoneEn,
                              ),
                              _readOnlyRow(
                                context,
                                label: 'Woreda',
                                value: userInfo.woredaEn,
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: BrandSpacing.sectionLo),
                      ],

                      // ── EXPORT & IMPORT ─────────────────────────── (hidden for now)
                      // SettingsSection(
                      //   title: 'Backup',
                      //   child: ...,
                      // ),

                      // ── RECOVERY ──────────────────────────────────────
                      SettingsSection(
                        title: 'Recovery',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'If you lose access, recovery options help you get back into Ahadu without losing your vault.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                                height: 1.45,
                              ),
                            ),
                            SizedBox(height: BrandSpacing.md),
                            Text(
                              'Create a recovery file to download or share to another app '
                              'and store offline (demo plaintext only—in production this would be encrypted).',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                                height: 1.45,
                              ),
                            ),
                            SizedBox(height: BrandSpacing.md),
                            FilledButton.icon(
                              onPressed: _exportingRecovery ? null : _createRecoveryFile,
                              icon: _exportingRecovery
                                  ? SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: scheme.onSecondary,
                                      ),
                                    )
                                  : const Icon(Icons.file_download_outlined),
                              label: const Text('Create recovery file'),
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
                            SizedBox(height: BrandSpacing.lg),
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(Icons.mark_email_read_outlined, color: scheme.primary),
                              title: const Text('Recovery email'),
                              subtitle: const Text('Same as sign-in email until you add another'),
                              trailing: Icon(Icons.chevron_right_rounded,
                                  color: scheme.onSurfaceVariant.withValues(alpha: 0.65)),
                              onTap: () => _comingSoon('Recovery email'),
                            ),
                            Divider(height: 1, color: scheme.outlineVariant.withValues(alpha: 0.35)),
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(Icons.phone_android_outlined, color: scheme.primary),
                              title: const Text('Recovery phone'),
                              subtitle: const Text('SMS or authenticator backup'),
                              trailing: Icon(Icons.chevron_right_rounded,
                                  color: scheme.onSurfaceVariant.withValues(alpha: 0.65)),
                              onTap: () => _comingSoon('Recovery phone'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
        );
      },
    );
  }
}

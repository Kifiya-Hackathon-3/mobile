import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../settings/widgets/settings_section.dart';
import '../../theme/brand_spacing.dart';

/// Edit display name, email, and see recovery entry points (demo / local only).
class AccountDetailsPage extends StatefulWidget {
  const AccountDetailsPage({super.key});

  @override
  State<AccountDetailsPage> createState() => _AccountDetailsPageState();
}

class _AccountDetailsPageState extends State<AccountDetailsPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  bool _exportingRecovery = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: 'Mr. Natnael');
    _emailController = TextEditingController(text: 'natnael@example.com');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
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

  void _comingSoon(String label) {
    HapticFeedback.selectionClick();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('$label — coming soon.'),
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
          text:
              'Ahadu recovery file — keep private and offline. (Demo content.)',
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bottomPad =
        BrandSpacing.sectionHi + MediaQuery.viewPaddingOf(context).bottom;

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
      body: Form(
        key: _formKey,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            BrandSpacing.md,
            BrandSpacing.md,
            BrandSpacing.md,
            bottomPad,
          ),
          children: [
            SettingsSection(
              title: 'Profile photo',
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundColor: scheme.secondaryContainer.withValues(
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
                          onPressed: () => _comingSoon('Change photo'),
                          icon: const Icon(Icons.photo_camera_outlined, size: 20),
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
                    decoration: _fieldDecoration(context, 'Display name'),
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
                    textInputAction: TextInputAction.done,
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
                ],
              ),
            ),
            SizedBox(height: BrandSpacing.sectionLo),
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
                      disabledBackgroundColor:
                          scheme.secondary.withValues(alpha: 0.5),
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
                    leading: Icon(
                      Icons.mark_email_read_outlined,
                      color: scheme.primary,
                    ),
                    title: const Text('Recovery email'),
                    subtitle: const Text('Same as sign-in email until you add another'),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: scheme.onSurfaceVariant.withValues(alpha: 0.65),
                    ),
                    onTap: () => _comingSoon('Recovery email'),
                  ),
                  Divider(
                    height: 1,
                    color: scheme.outlineVariant.withValues(alpha: 0.35),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.phone_android_outlined,
                      color: scheme.primary,
                    ),
                    title: const Text('Recovery phone'),
                    subtitle: const Text('SMS or authenticator backup'),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: scheme.onSurfaceVariant.withValues(alpha: 0.65),
                    ),
                    onTap: () => _comingSoon('Recovery phone'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

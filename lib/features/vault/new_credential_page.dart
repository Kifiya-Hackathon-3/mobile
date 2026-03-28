import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/models/vault_credential.dart';
import '../../core/services/credential_provider.dart';
import '../../theme/brand_spacing.dart';

const _iconOptions = <({IconData icon, String name})>[
  (icon: Icons.key_rounded, name: 'key_rounded'),
  (icon: Icons.badge_outlined, name: 'badge_outlined'),
  (icon: Icons.lock_outlined, name: 'lock_outlined'),
  (icon: Icons.sticky_note_2_outlined, name: 'sticky_note_2_outlined'),
  (icon: Icons.account_balance_wallet_outlined, name: 'account_balance_wallet_outlined'),
  (icon: Icons.star_outline_rounded, name: 'star_outline_rounded'),
  (icon: Icons.image_outlined, name: 'image_outlined'),
  (icon: Icons.fingerprint_rounded, name: 'fingerprint_rounded'),
];

class NewCredentialPage extends StatefulWidget {
  const NewCredentialPage({super.key});

  @override
  State<NewCredentialPage> createState() => _NewCredentialPageState();
}

class _NewCredentialPageState extends State<NewCredentialPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final _noteController = TextEditingController();
  final _tokenController = TextEditingController();

  // 'none' | 'token' | 'image'
  String _artifactType = 'none';
  String? _imagePath; // picked image path
  String _selectedIconName = _iconOptions.first.name;
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _noteController.dispose();
    _tokenController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final source = await _showImageSourceDialog();
    if (source == null) return;

    if (source == ImageSource.camera) {
      final status = await Permission.camera.request();
      if (!mounted) return;
      if (status.isPermanentlyDenied) {
        _showPermissionDeniedSnackBar();
        return;
      }
      if (!status.isGranted) return;
    } else {
      // permission_handler automatically maps:
      //   Permission.photos  → READ_MEDIA_IMAGES  (Android 13+, SDK 33+)
      //   Permission.storage → READ_EXTERNAL_STORAGE (Android ≤12, SDK ≤32)
      // Request both; the plugin ignores whichever doesn't apply on this SDK.
      final photosStatus = await Permission.photos.request();
      final storageStatus = await Permission.storage.request();
      if (!mounted) return;

      final granted = photosStatus.isGranted ||
          photosStatus.isLimited ||
          storageStatus.isGranted;
      final permanentlyDenied =
          photosStatus.isPermanentlyDenied && storageStatus.isPermanentlyDenied;

      if (permanentlyDenied) {
        _showPermissionDeniedSnackBar();
        return;
      }
      if (!granted) return;
    }

    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source, imageQuality: 85);
    if (picked != null && mounted) {
      setState(() {
        _imagePath = picked.path;
        _selectedIconName = 'image_outlined';
      });
    }
  }

  void _showPermissionDeniedSnackBar() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: const Text('Permission denied. Open Settings to allow access.'),
        action: SnackBarAction(
          label: 'Settings',
          onPressed: openAppSettings,
        ),
      ),
    );
  }


  Future<ImageSource?> _showImageSourceDialog() {
    return showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_artifactType == 'image' && _imagePath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Please pick an image or change artifact type.'),
        ),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final credential = VaultCredential.create(
        name: _nameController.text.trim(),
        description: _descController.text.trim(),
        note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
        artifactType: _artifactType == 'none' ? null : _artifactType,
        artifactData: switch (_artifactType) {
          'token' => _tokenController.text.trim().isEmpty ? null : _tokenController.text.trim(),
          'image' => _imagePath != null
              ? base64Encode(await File(_imagePath!).readAsBytes())
              : null,
          _ => null,
        },
        iconName: _selectedIconName,
      );
      await CredentialProvider.instance.add(credential);
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('New Credential'),
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            BrandSpacing.md,
            BrandSpacing.md,
            BrandSpacing.md,
            BrandSpacing.sectionHi,
          ),
          children: [
            // ── Basic info ──────────────────────────────────────────
            _SectionLabel('Basic info'),
            SizedBox(height: BrandSpacing.sm),
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Name *',
                prefixIcon: Icon(Icons.label_outline_rounded),
              ),
              textCapitalization: TextCapitalization.words,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Name is required' : null,
            ),
            SizedBox(height: BrandSpacing.md),
            TextFormField(
              controller: _descController,
              decoration: const InputDecoration(
                labelText: 'Description *',
                prefixIcon: Icon(Icons.short_text_rounded),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Description is required' : null,
            ),
            SizedBox(height: BrandSpacing.md),
            TextFormField(
              controller: _noteController,
              decoration: const InputDecoration(
                labelText: 'Note (optional)',
                prefixIcon: Icon(Icons.notes_rounded),
                alignLabelWithHint: true,
              ),
              maxLines: 3,
            ),

            // ── Artifact ─────────────────────────────────────────────
            SizedBox(height: BrandSpacing.lg),
            _SectionLabel('Artifact'),
            SizedBox(height: BrandSpacing.sm),
            _ArtifactTypePicker(
              value: _artifactType,
              onChanged: (v) => setState(() {
                _artifactType = v;
                if (v != 'image') _imagePath = null;
              }),
            ),
            if (_artifactType == 'token') ...[
              SizedBox(height: BrandSpacing.md),
              TextFormField(
                controller: _tokenController,
                decoration: const InputDecoration(
                  labelText: 'Token / Text',
                  hintText: 'Paste your token or text here',
                  alignLabelWithHint: true,
                  prefixIcon: Icon(Icons.vpn_key_outlined),
                ),
                maxLines: 4,
              ),
            ],
            if (_artifactType == 'image') ...[
              SizedBox(height: BrandSpacing.md),
              _ImagePickerArea(
                imagePath: _imagePath,
                onTap: _pickImage,
              ),
            ],

            // ── Icon ─────────────────────────────────────────────────
            SizedBox(height: BrandSpacing.lg),
            _SectionLabel('Icon'),
            SizedBox(height: BrandSpacing.sm),
            _IconPicker(
              options: _iconOptions,
              selected: _selectedIconName,
              onSelect: (name) => setState(() => _selectedIconName = name),
            ),

            // ── Save ─────────────────────────────────────────────────
            SizedBox(height: BrandSpacing.sectionLo),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : const Icon(Icons.save_rounded),
              label: const Text('Save to Vault'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Sub-widgets ──────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Text(
      text.toUpperCase(),
      style: theme.textTheme.labelSmall?.copyWith(
        letterSpacing: 0.9,
        fontWeight: FontWeight.w700,
        color: scheme.onSurfaceVariant.withValues(alpha: 0.75),
      ),
    );
  }
}

class _ArtifactTypePicker extends StatelessWidget {
  const _ArtifactTypePicker({required this.value, required this.onChanged});
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    const types = [
      (value: 'none', label: 'None', icon: Icons.block_rounded),
      (value: 'token', label: 'Token / Text', icon: Icons.vpn_key_outlined),
      (value: 'image', label: 'Image', icon: Icons.image_outlined),
    ];
    final scheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        for (final t in types) ...[
          Expanded(
            child: GestureDetector(
              onTap: () => onChanged(t.value),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(vertical: BrandSpacing.sm),
                decoration: BoxDecoration(
                  color: value == t.value
                      ? scheme.secondaryContainer
                      : scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: value == t.value
                        ? scheme.secondary
                        : scheme.outlineVariant.withValues(alpha: 0.4),
                    width: value == t.value ? 2 : 1,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      t.icon,
                      size: 22,
                      color: value == t.value
                          ? scheme.onSecondaryContainer
                          : scheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      t.label,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: value == t.value
                                ? scheme.onSecondaryContainer
                                : scheme.onSurfaceVariant,
                            fontWeight: value == t.value
                                ? FontWeight.w700
                                : FontWeight.normal,
                          ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (t != types.last) const SizedBox(width: BrandSpacing.sm),
        ],
      ],
    );
  }
}

class _ImagePickerArea extends StatelessWidget {
  const _ImagePickerArea({required this.imagePath, required this.onTap});
  final String? imagePath;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 180,
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: imagePath != null
                ? scheme.primary.withValues(alpha: 0.6)
                : scheme.outlineVariant.withValues(alpha: 0.5),
            width: imagePath != null ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: imagePath != null
            ? Stack(
                fit: StackFit.expand,
                children: [
                  Image.file(
                    File(imagePath!),
                    fit: BoxFit.cover,
                  ),
                  Positioned(
                    bottom: 8,
                    right: 8,
                    child: Material(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(20),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: onTap,
                        child: const Padding(
                          padding: EdgeInsets.all(8),
                          child: Icon(Icons.edit_rounded,
                              size: 18, color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_photo_alternate_rounded,
                      size: 44, color: scheme.onSurfaceVariant.withValues(alpha: 0.55)),
                  const SizedBox(height: 8),
                  Text(
                    'Tap to add image',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Camera or gallery',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
                        ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _IconPicker extends StatelessWidget {
  const _IconPicker({
    required this.options,
    required this.selected,
    required this.onSelect,
  });
  final List<({IconData icon, String name})> options;
  final String selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Wrap instead of Row to avoid overflow
    return Wrap(
      spacing: BrandSpacing.sm,
      runSpacing: BrandSpacing.sm,
      children: [
        for (final opt in options)
          GestureDetector(
            onTap: () => onSelect(opt.name),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.all(BrandSpacing.sm),
              decoration: BoxDecoration(
                color: selected == opt.name
                    ? scheme.primaryContainer
                    : scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: selected == opt.name
                      ? scheme.primary
                      : scheme.outlineVariant.withValues(alpha: 0.5),
                  width: selected == opt.name ? 2 : 1,
                ),
              ),
              child: Icon(
                opt.icon,
                size: 26,
                color: selected == opt.name
                    ? scheme.onPrimaryContainer
                    : scheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}

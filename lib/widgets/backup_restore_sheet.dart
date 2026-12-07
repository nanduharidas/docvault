import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../app/theme.dart';
import '../providers/vault_providers.dart';

/// Bottom sheet for exporting and restoring offline .zip backups.
class BackupRestoreSheet extends ConsumerStatefulWidget {
  const BackupRestoreSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: DocVaultColors.scrim.withValues(alpha: 0.45),
      useSafeArea: true,
      builder: (_) => const BackupRestoreSheet(),
    );
  }

  @override
  ConsumerState<BackupRestoreSheet> createState() => _BackupRestoreSheetState();
}

class _BackupRestoreSheetState extends ConsumerState<BackupRestoreSheet> {
  bool _isBusy = false;
  String? _statusMessage;
  bool _isError = false;

  Future<void> _exportBackup() async {
    setState(() {
      _isBusy = true;
      _statusMessage = null;
      _isError = false;
    });

    try {
      final docs = await ref.read(databaseServiceProvider).getAllDocuments();
      if (docs.isEmpty) {
        if (mounted) {
          setState(() {
            _isBusy = false;
            _isError = true;
            _statusMessage = 'Add at least one document before exporting.';
          });
        }
        return;
      }

      final zipFile =
          await ref.read(fileVaultServiceProvider).exportBackupZip(docs);

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(zipFile.path)],
          text: 'DocVault offline backup (${docs.length} documents)',
          subject: 'DocVault Backup',
        ),
      );

      if (mounted) {
        setState(() {
          _isBusy = false;
          _isError = false;
          _statusMessage =
              'Exported ${docs.length} document${docs.length == 1 ? '' : 's'} to .zip.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isBusy = false;
          _isError = true;
          _statusMessage = 'Backup export failed: $e';
        });
      }
    }
  }

  Future<void> _restoreBackup() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restore from .zip?'),
        content: const Text(
          'Restoring a backup replaces your current vault documents with the files inside the selected .zip archive.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            style: TextButton.styleFrom(
              minimumSize: const Size(64, DocVaultSpacing.minTouchTarget),
            ),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: DocVaultColors.primary,
              minimumSize: const Size(88, DocVaultSpacing.minTouchTarget),
            ),
            child: const Text('Choose .zip'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _isBusy = true;
      _statusMessage = null;
      _isError = false;
    });

    try {
      final count =
          await ref.read(allDocumentsProvider.notifier).restoreFromBackup();
      if (!mounted) return;
      if (count < 0) {
        setState(() => _isBusy = false);
        return;
      }

      setState(() {
        _isBusy = false;
        _isError = false;
        _statusMessage =
            'Restored $count document${count == 1 ? '' : 's'} offline.';
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _isBusy = false;
          _isError = true;
          _statusMessage = 'Restore failed: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 448),
        child: Container(
          decoration: const BoxDecoration(
            color: DocVaultColors.surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(DocVaultRadii.xl),
            ),
            border: Border(
              top: BorderSide(color: DocVaultColors.outline),
              left: BorderSide(color: DocVaultColors.outline),
              right: BorderSide(color: DocVaultColors.outline),
            ),
            boxShadow: DocVaultShadows.softShadowSheet,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(
                  top: DocVaultSpacing.sm,
                  bottom: DocVaultSpacing.xs,
                ),
                child: Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: DocVaultColors.outline,
                      borderRadius: BorderRadius.circular(DocVaultRadii.full),
                    ),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: DocVaultSpacing.pageMargin,
                  vertical: DocVaultSpacing.md,
                ),
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: DocVaultColors.outline),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Backup & Restore',
                      style: DocVaultTypography.headlineMd(),
                    ),
                    Material(
                      color: DocVaultColors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(DocVaultRadii.md),
                        side: const BorderSide(color: DocVaultColors.outline),
                      ),
                      child: InkWell(
                        onTap:
                            _isBusy ? null : () => Navigator.of(context).pop(),
                        borderRadius: BorderRadius.circular(DocVaultRadii.md),
                        child: const SizedBox(
                          width: DocVaultSpacing.minTouchTarget,
                          height: DocVaultSpacing.minTouchTarget,
                          child: Icon(
                            Icons.close_rounded,
                            size: 22,
                            color: DocVaultColors.onSurface,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(DocVaultSpacing.pageMargin),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Your files stay on this device. Export a .zip archive to transfer or keep a safe copy.',
                      style: DocVaultTypography.bodyMd(
                        color: DocVaultColors.onSurfaceMuted,
                      ),
                    ),
                    const SizedBox(height: DocVaultSpacing.lg),
                    _BackupActionTile(
                      icon: Icons.folder_zip_outlined,
                      title: 'Export .zip Backup',
                      subtitle: 'Bundle all saved PDFs, photos, and expiry dates',
                      iconBg: DocVaultColors.primarySoft,
                      iconFg: DocVaultColors.onPrimarySoft,
                      onTap: _isBusy ? null : _exportBackup,
                    ),
                    const SizedBox(height: DocVaultSpacing.md),
                    _BackupActionTile(
                      icon: Icons.restore_page_outlined,
                      title: 'Restore from .zip',
                      subtitle: 'Import documents from a DocVault backup file',
                      iconBg: DocVaultColors.surfaceMuted,
                      iconFg: DocVaultColors.onSurface,
                      onTap: _isBusy ? null : _restoreBackup,
                    ),
                    if (_isBusy) ...[
                      const SizedBox(height: DocVaultSpacing.lg),
                      const Center(
                        child: CircularProgressIndicator(
                          color: DocVaultColors.primary,
                        ),
                      ),
                    ],
                    if (_statusMessage != null) ...[
                      const SizedBox(height: DocVaultSpacing.md),
                      Container(
                        padding: const EdgeInsets.all(DocVaultSpacing.md),
                        decoration: BoxDecoration(
                          color: _isError
                              ? DocVaultColors.expired
                              : DocVaultColors.valid,
                          borderRadius: BorderRadius.circular(DocVaultRadii.md),
                        ),
                        child: Text(
                          _statusMessage!,
                          style: DocVaultTypography.labelMd(
                            color: _isError
                                ? DocVaultColors.onExpired
                                : DocVaultColors.onValid,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: DocVaultSpacing.md),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BackupActionTile extends StatelessWidget {
  const _BackupActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.iconBg,
    required this.iconFg,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color iconBg;
  final Color iconFg;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: DocVaultColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(DocVaultRadii.lg),
        side: const BorderSide(color: DocVaultColors.outline),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(DocVaultRadii.lg),
        child: Padding(
          padding: const EdgeInsets.all(DocVaultSpacing.lg),
          child: Row(
            children: [
              Container(
                width: DocVaultSpacing.minTouchTarget,
                height: DocVaultSpacing.minTouchTarget,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(DocVaultRadii.md),
                ),
                child: Icon(icon, size: 22, color: iconFg),
              ),
              const SizedBox(width: DocVaultSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: DocVaultTypography.titleMd()),
                    const SizedBox(height: 2),
                    Text(subtitle, style: DocVaultTypography.bodySm()),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: DocVaultColors.onSurfaceMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../app/theme.dart';
import '../models/document_item.dart';
import '../providers/vault_providers.dart';
import '../widgets/backup_restore_sheet.dart';
import '../widgets/doc_card.dart';
import '../widgets/pinned_strip.dart';
import '../widgets/upload_document_sheet.dart';
import 'document_viewer_screen.dart';

/// Main offline vault screen matching `Vault Home` in docs/DESIGN.md.
class VaultHomeScreen extends ConsumerStatefulWidget {
  const VaultHomeScreen({super.key});

  @override
  ConsumerState<VaultHomeScreen> createState() => _VaultHomeScreenState();
}

class _VaultHomeScreenState extends ConsumerState<VaultHomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  final LocalAuthentication _localAuth = LocalAuthentication();
  bool _isAuthenticating = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showToast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message, textAlign: TextAlign.center),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(milliseconds: 1800),
          margin: const EdgeInsets.symmetric(
            horizontal: DocVaultSpacing.xl,
            vertical: DocVaultSpacing.xl,
          ),
        ),
      );
  }

  Future<void> _lockVault() async {
    try {
      final isSupported = await _localAuth.isDeviceSupported();
      final canCheckBiometrics = await _localAuth.canCheckBiometrics;

      if (!isSupported && !canCheckBiometrics) {
        _showToast('Set a device PIN or fingerprint in Android Settings');
        return;
      }

      ref.read(vaultLockedProvider.notifier).lock();
      await _unlockVault();
    } catch (_) {
      ref.read(vaultLockedProvider.notifier).lock();
    }
  }

  Future<void> _unlockVault() async {
    if (_isAuthenticating) return;
    setState(() => _isAuthenticating = true);

    try {
      final isSupported = await _localAuth.isDeviceSupported();
      final canCheckBiometrics = await _localAuth.canCheckBiometrics;

      if (!isSupported && !canCheckBiometrics) {
        ref.read(vaultLockedProvider.notifier).unlock();
        _showToast('No device lock configured — vault unlocked');
        return;
      }

      final authenticated = await _localAuth.authenticate(
        localizedReason: 'Unlock DocVault to access your offline documents',
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );

      if (!mounted) return;
      if (authenticated) {
        ref.read(vaultLockedProvider.notifier).unlock();
        _showToast('Vault unlocked');
      }
    } on LocalAuthException catch (e) {
      if (mounted) {
        _showToast(e.description ?? 'Authentication cancelled');
      }
    } catch (_) {
      if (mounted) {
        _showToast('Could not verify identity');
      }
    } finally {
      if (mounted) {
        setState(() => _isAuthenticating = false);
      }
    }
  }

  Future<void> _openUploadSheet() async {
    final created = await UploadDocumentSheet.show(context);
    if (created != null && mounted) {
      _showToast('Saved ${created.title}');
    }
  }

  Future<void> _openViewer(DocumentItem document) async {
    final deleted = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => DocumentViewerScreen(document: document),
      ),
    );
    if (deleted == true && mounted) {
      _showToast('Document deleted');
    }
  }

  Future<void> _shareDocument(DocumentItem document) async {
    final file = File(document.filePath);
    if (!await file.exists()) {
      _showToast('Offline file not found on device');
      return;
    }

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(document.filePath)],
        text: document.refNumber != null && document.refNumber!.isNotEmpty
            ? '${document.title} (${document.refNumber})'
            : document.title,
        subject: document.title,
      ),
    );
  }

  Future<void> _copyReference(String refNumber) async {
    await Clipboard.setData(ClipboardData(text: refNumber));
    _showToast('Copied $refNumber');
  }

  Future<void> _togglePin(DocumentItem document) async {
    final wasPinned = document.isPinned;
    await ref.read(allDocumentsProvider.notifier).togglePin(document);
    _showToast(
      wasPinned ? 'Removed from pinned' : 'Pinned to quick access',
    );
  }

  void _clearFilters() {
    _searchController.clear();
    ref.read(searchQueryProvider.notifier).clear();
    ref.read(selectedCategoryProvider.notifier).select(null);
  }

  @override
  Widget build(BuildContext context) {
    final isLocked = ref.watch(vaultLockedProvider);
    final query = ref.watch(searchQueryProvider);
    final selectedCategory = ref.watch(selectedCategoryProvider);
    final pinnedDocs = ref.watch(pinnedDocumentsProvider);
    final filteredDocsAsync = ref.watch(filteredDocumentsProvider);

    if (isLocked) {
      return _LockedVaultGate(
        isAuthenticating: _isAuthenticating,
        onUnlock: _unlockVault,
      );
    }

    return Scaffold(
      backgroundColor: DocVaultColors.canvas,
      floatingActionButton: Container(
        decoration: const BoxDecoration(
          borderRadius: BorderRadius.all(Radius.circular(DocVaultRadii.full)),
          boxShadow: DocVaultShadows.softShadowFab,
        ),
        child: Material(
          color: DocVaultColors.primary,
          borderRadius: BorderRadius.circular(DocVaultRadii.full),
          child: InkWell(
            onTap: _openUploadSheet,
            borderRadius: BorderRadius.circular(DocVaultRadii.full),
            child: Container(
              constraints: const BoxConstraints(
                minHeight: DocVaultSpacing.minTouchTarget,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: DocVaultSpacing.xl,
                vertical: DocVaultSpacing.md,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.add_rounded,
                    size: 20,
                    color: DocVaultColors.onPrimary,
                  ),
                  const SizedBox(width: DocVaultSpacing.sm),
                  Text(
                    'Upload',
                    style: DocVaultTypography.labelLg(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 448),
            child: Column(
              children: [
                // Sticky Top Bar
                Container(
                  padding: const EdgeInsets.fromLTRB(
                    DocVaultSpacing.pageMargin,
                    DocVaultSpacing.lg,
                    DocVaultSpacing.pageMargin,
                    DocVaultSpacing.md,
                  ),
                  decoration: const BoxDecoration(
                    color: DocVaultColors.canvas,
                    border: Border(
                      bottom: BorderSide(color: DocVaultColors.outline),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Text(
                            'DocVault',
                            style: DocVaultTypography.headlineLg(),
                          ),
                          const SizedBox(width: DocVaultSpacing.sm),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: DocVaultSpacing.sm,
                              vertical: DocVaultSpacing.xs,
                            ),
                            decoration: BoxDecoration(
                              color: DocVaultColors.primarySoft,
                              borderRadius:
                                  BorderRadius.circular(DocVaultRadii.full),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.cloud_off_rounded,
                                  size: 14,
                                  color: DocVaultColors.onPrimarySoft,
                                ),
                                const SizedBox(width: DocVaultSpacing.xs),
                                Text(
                                  'Offline',
                                  style: DocVaultTypography.labelSm(
                                    color: DocVaultColors.onPrimarySoft,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          _TopBarIconButton(
                            icon: Icons.lock_outline_rounded,
                            tooltip: 'Lock Vault',
                            onPressed: _lockVault,
                          ),
                          const SizedBox(width: DocVaultSpacing.sm),
                          _TopBarIconButton(
                            icon: Icons.folder_zip_outlined,
                            tooltip: 'Backup and Restore .zip',
                            onPressed: () => BackupRestoreSheet.show(context),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Scrollable Body
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      DocVaultSpacing.pageMargin,
                      DocVaultSpacing.lg,
                      DocVaultSpacing.pageMargin,
                      96,
                    ),
                    children: [
                      // Search Bar
                      Container(
                        decoration: BoxDecoration(
                          color: DocVaultColors.surface,
                          borderRadius: BorderRadius.circular(DocVaultRadii.md),
                          boxShadow: DocVaultShadows.softShadow,
                        ),
                        child: TextField(
                          controller: _searchController,
                          onChanged: (value) => ref
                              .read(searchQueryProvider.notifier)
                              .setQuery(value),
                          style: DocVaultTypography.bodyMd(),
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            hintText:
                                'Search RC, PUC, insurance, certificates, or ID no...',
                            hintStyle: DocVaultTypography.bodyMd(
                              color: DocVaultColors.onSurfaceMuted,
                            ),
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              size: 20,
                              color: DocVaultColors.onSurfaceMuted,
                            ),
                            suffixIcon: query.isNotEmpty
                                ? IconButton(
                                    tooltip: 'Clear search',
                                    constraints: const BoxConstraints(
                                      minWidth: DocVaultSpacing.minTouchTarget,
                                      minHeight: DocVaultSpacing.minTouchTarget,
                                    ),
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 20,
                                      color: DocVaultColors.onSurfaceMuted,
                                    ),
                                    onPressed: () {
                                      _searchController.clear();
                                      ref
                                          .read(searchQueryProvider.notifier)
                                          .clear();
                                    },
                                  )
                                : null,
                            filled: true,
                            fillColor: DocVaultColors.surface,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: DocVaultSpacing.md,
                              vertical: DocVaultSpacing.md,
                            ),
                            constraints: const BoxConstraints(
                              minHeight: DocVaultSpacing.minTouchTarget,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius:
                                  BorderRadius.circular(DocVaultRadii.md),
                              borderSide: const BorderSide(
                                color: DocVaultColors.outline,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius:
                                  BorderRadius.circular(DocVaultRadii.md),
                              borderSide: const BorderSide(
                                color: DocVaultColors.primary,
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Pinned Quick-Access Strip
                      if (pinnedDocs.isNotEmpty) ...[
                        const SizedBox(height: DocVaultSpacing.lg),
                        PinnedStrip(
                          documents: pinnedDocs,
                          onOpenDocument: _openViewer,
                        ),
                      ],

                      const SizedBox(height: DocVaultSpacing.lg),

                      // Category Filter Chips
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _CategoryChip(
                              label: 'All',
                              selected: selectedCategory == null,
                              onTap: () => ref
                                  .read(selectedCategoryProvider.notifier)
                                  .select(null),
                            ),
                            for (final cat in DocumentCategory.values) ...[
                              const SizedBox(width: DocVaultSpacing.sm),
                              _CategoryChip(
                                label: cat.label,
                                selected: selectedCategory == cat,
                                onTap: () => ref
                                    .read(selectedCategoryProvider.notifier)
                                    .select(cat),
                              ),
                            ],
                          ],
                        ),
                      ),

                      const SizedBox(height: DocVaultSpacing.lg),

                      // Document Card List
                      switch (filteredDocsAsync) {
                        AsyncLoading() => const Padding(
                            padding: EdgeInsets.symmetric(
                              vertical: DocVaultSpacing.xxl,
                            ),
                            child: Center(
                              child: CircularProgressIndicator(
                                color: DocVaultColors.primary,
                              ),
                            ),
                          ),
                        AsyncError(:final error) => Container(
                            padding: const EdgeInsets.all(DocVaultSpacing.xl),
                            decoration: BoxDecoration(
                              color: DocVaultColors.surface,
                              borderRadius:
                                  BorderRadius.circular(DocVaultRadii.lg),
                              border:
                                  Border.all(color: DocVaultColors.outline),
                              boxShadow: DocVaultShadows.softShadow,
                            ),
                            child: Text(
                              'Unable to load documents: $error',
                              style: DocVaultTypography.bodyMd(
                                color: DocVaultColors.onExpired,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        AsyncData(:final value) => value.isEmpty
                            ? _EmptyVaultCard(
                                isFiltering: query.trim().isNotEmpty ||
                                    selectedCategory != null,
                                onClearFilters: _clearFilters,
                                onUpload: _openUploadSheet,
                              )
                            : Column(
                                children: [
                                  for (var i = 0; i < value.length; i++) ...[
                                    if (i > 0)
                                      const SizedBox(
                                        height: DocVaultSpacing.md,
                                      ),
                                    DocCard(
                                      document: value[i],
                                      onTap: () => _openViewer(value[i]),
                                      onTogglePin: () => _togglePin(value[i]),
                                      onShare: () => _shareDocument(value[i]),
                                      onCopyRef: _copyReference,
                                    ),
                                  ],
                                ],
                              ),
                      },
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TopBarIconButton extends StatelessWidget {
  const _TopBarIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: Container(
          decoration: BoxDecoration(
            color: DocVaultColors.surface,
            borderRadius: BorderRadius.circular(DocVaultRadii.md),
            border: Border.all(color: DocVaultColors.outline),
            boxShadow: DocVaultShadows.softShadow,
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(DocVaultRadii.md),
            child: InkWell(
              onTap: onPressed,
              borderRadius: BorderRadius.circular(DocVaultRadii.md),
              child: SizedBox(
                width: DocVaultSpacing.minTouchTarget,
                height: DocVaultSpacing.minTouchTarget,
                child: Icon(
                  icon,
                  size: 22,
                  color: DocVaultColors.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Container(
        decoration: BoxDecoration(
          color: selected
              ? DocVaultColors.primary
              : DocVaultColors.surfaceMuted,
          borderRadius: BorderRadius.circular(DocVaultRadii.full),
          border: selected
              ? null
              : Border.all(color: DocVaultColors.outline),
          boxShadow: selected ? DocVaultShadows.softShadow : null,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(DocVaultRadii.full),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(DocVaultRadii.full),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: DocVaultSpacing.minTouchTarget,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: DocVaultSpacing.lg,
                  vertical: DocVaultSpacing.sm,
                ),
                child: Center(
                  child: Text(
                    label,
                    style: DocVaultTypography.labelMd(
                      color: selected
                          ? DocVaultColors.onPrimary
                          : DocVaultColors.onSurfaceMuted,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyVaultCard extends StatelessWidget {
  const _EmptyVaultCard({
    required this.isFiltering,
    required this.onClearFilters,
    required this.onUpload,
  });

  final bool isFiltering;
  final VoidCallback onClearFilters;
  final VoidCallback onUpload;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(DocVaultSpacing.xl),
      decoration: BoxDecoration(
        color: DocVaultColors.surface,
        borderRadius: BorderRadius.circular(DocVaultRadii.lg),
        border: Border.all(color: DocVaultColors.outline),
        boxShadow: DocVaultShadows.softShadow,
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: DocVaultColors.primarySoft,
              borderRadius: BorderRadius.circular(DocVaultRadii.lg),
            ),
            child: Icon(
              isFiltering
                  ? Icons.search_off_rounded
                  : Icons.folder_copy_outlined,
              size: 28,
              color: DocVaultColors.primary,
            ),
          ),
          const SizedBox(height: DocVaultSpacing.md),
          Text(
            isFiltering
                ? 'No matching documents'
                : 'Your offline vault is ready',
            style: DocVaultTypography.titleMd(),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: DocVaultSpacing.xs),
          Text(
            isFiltering
                ? 'Try another keyword or clear the category filter.'
                : 'Tap + Upload below to store RC, PUC, insurance policies, certificates, or IDs safely on this device.',
            style: DocVaultTypography.bodySm(),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: DocVaultSpacing.lg),
          OutlinedButton(
            onPressed: isFiltering ? onClearFilters : onUpload,
            style: OutlinedButton.styleFrom(
              foregroundColor: DocVaultColors.primary,
              side: const BorderSide(color: DocVaultColors.outline),
              minimumSize: const Size(140, DocVaultSpacing.minTouchTarget),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(DocVaultRadii.md),
              ),
            ),
            child: Text(
              isFiltering ? 'Clear filters' : 'Add your first document',
              style: DocVaultTypography.labelMd(color: DocVaultColors.primary),
            ),
          ),
        ],
      ),
    );
  }
}

class _LockedVaultGate extends StatelessWidget {
  const _LockedVaultGate({
    required this.isAuthenticating,
    required this.onUnlock,
  });

  final bool isAuthenticating;
  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DocVaultColors.canvas,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(DocVaultSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Container(
                padding: const EdgeInsets.all(DocVaultSpacing.xl),
                decoration: BoxDecoration(
                  color: DocVaultColors.surface,
                  borderRadius: BorderRadius.circular(DocVaultRadii.lg),
                  border: Border.all(color: DocVaultColors.outline),
                  boxShadow: DocVaultShadows.softShadow,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: DocVaultColors.primarySoft,
                        borderRadius: BorderRadius.circular(DocVaultRadii.lg),
                      ),
                      child: const Icon(
                        Icons.lock_outline_rounded,
                        size: 32,
                        color: DocVaultColors.primary,
                      ),
                    ),
                    const SizedBox(height: DocVaultSpacing.lg),
                    Text(
                      'DocVault Locked',
                      style: DocVaultTypography.headlineMd(),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: DocVaultSpacing.xs),
                    Text(
                      'Verify with your fingerprint, face, or device PIN to view your offline documents.',
                      style: DocVaultTypography.bodyMd(
                        color: DocVaultColors.onSurfaceMuted,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: DocVaultSpacing.xl),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: isAuthenticating ? null : onUnlock,
                        style: FilledButton.styleFrom(
                          backgroundColor: DocVaultColors.primary,
                          foregroundColor: DocVaultColors.onPrimary,
                          minimumSize: const Size(
                            double.infinity,
                            DocVaultSpacing.minTouchTarget,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(DocVaultRadii.md),
                          ),
                        ),
                        icon: isAuthenticating
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: DocVaultColors.onPrimary,
                                ),
                              )
                            : const Icon(Icons.fingerprint_rounded, size: 22),
                        label: Text(
                          isAuthenticating ? 'Verifying...' : 'Unlock Vault',
                          style: DocVaultTypography.labelLg(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

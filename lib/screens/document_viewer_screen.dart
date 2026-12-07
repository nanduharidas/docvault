import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:share_plus/share_plus.dart';

import '../app/theme.dart';
import '../models/document_item.dart';
import '../providers/vault_providers.dart';
import '../widgets/upload_document_sheet.dart';

/// Full-screen offline document viewer supporting PDFs, zoomable images, share, edit, and delete.
class DocumentViewerScreen extends ConsumerStatefulWidget {
  const DocumentViewerScreen({
    super.key,
    required this.document,
  });

  final DocumentItem document;

  @override
  ConsumerState<DocumentViewerScreen> createState() =>
      _DocumentViewerScreenState();
}

class _DocumentViewerScreenState extends ConsumerState<DocumentViewerScreen> {
  late DocumentItem _document;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _document = widget.document;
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

  Future<void> _copyRef(String ref) async {
    await Clipboard.setData(ClipboardData(text: ref));
    _showToast('Copied $ref');
  }

  Future<void> _shareDocument() async {
    final file = File(_document.filePath);
    if (!await file.exists()) {
      _showToast('Document file is missing on device');
      return;
    }

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(_document.filePath)],
        text: _document.refNumber != null && _document.refNumber!.isNotEmpty
            ? '${_document.title} (${_document.refNumber})'
            : _document.title,
        subject: _document.title,
      ),
    );
  }

  Future<void> _editDocument() async {
    final updated = await UploadDocumentSheet.show(
      context,
      initialDocument: _document,
    );
    if (updated != null && mounted) {
      setState(() => _document = updated);
      _showToast('Document updated');
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete document?'),
        content: Text(
          'Remove "${_document.title}" and its local offline file permanently? This cannot be undone.',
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
              backgroundColor: DocVaultColors.onExpired,
              foregroundColor: DocVaultColors.onPrimary,
              minimumSize: const Size(80, DocVaultSpacing.minTouchTarget),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isDeleting = true);
    try {
      await ref.read(allDocumentsProvider.notifier).deleteDocument(_document);
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isDeleting = false);
        _showToast('Could not delete document');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final refNumber = _document.refNumber?.trim();
    final status = _document.expiryStatus();
    final statusText = _document.statusLabel();
    final statusStyle = DocVaultStatusStyle.of(status);
    final fileExists = File(_document.filePath).existsSync();

    return Scaffold(
      backgroundColor: DocVaultColors.canvas,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 448),
            child: Column(
              children: [
                // Viewer Top Bar
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: DocVaultSpacing.pageMargin,
                    vertical: DocVaultSpacing.md,
                  ),
                  decoration: const BoxDecoration(
                    color: DocVaultColors.surface,
                    border: Border(
                      bottom: BorderSide(color: DocVaultColors.outline),
                    ),
                  ),
                  child: Row(
                    children: [
                      _ViewerIconButton(
                        icon: Icons.arrow_back_rounded,
                        tooltip: 'Close preview',
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      const SizedBox(width: DocVaultSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _document.title,
                              style: DocVaultTypography.titleLg(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              _document.docType,
                              style: DocVaultTypography.bodySm(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: DocVaultSpacing.xs),
                      _ViewerIconButton(
                        icon: Icons.edit_outlined,
                        tooltip: 'Edit document',
                        onPressed: _isDeleting ? null : _editDocument,
                      ),
                      const SizedBox(width: DocVaultSpacing.xs),
                      _ViewerIconButton(
                        icon: Icons.share_outlined,
                        tooltip: 'Share document',
                        onPressed: _isDeleting ? null : _shareDocument,
                      ),
                      const SizedBox(width: DocVaultSpacing.xs),
                      _ViewerIconButton(
                        icon: Icons.delete_outline_rounded,
                        tooltip: 'Delete document',
                        iconColor: DocVaultColors.onExpired,
                        backgroundColor: DocVaultColors.expired,
                        onPressed: _isDeleting ? null : _confirmDelete,
                      ),
                    ],
                  ),
                ),

                // Viewer Body
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(DocVaultSpacing.pageMargin),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if ((refNumber != null && refNumber.isNotEmpty) ||
                            statusText != null) ...[
                          Container(
                            padding: const EdgeInsets.all(DocVaultSpacing.lg),
                            decoration: BoxDecoration(
                              color: DocVaultColors.surface,
                              borderRadius:
                                  BorderRadius.circular(DocVaultRadii.lg),
                              border: Border.all(color: DocVaultColors.outline),
                              boxShadow: DocVaultShadows.softShadow,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      refNumber != null && refNumber.isNotEmpty
                                          ? 'Reference No.'
                                          : 'Status',
                                      style: DocVaultTypography.labelMd(
                                        color: DocVaultColors.onSurfaceMuted,
                                      ),
                                    ),
                                    if (statusText != null &&
                                        statusStyle != null)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: DocVaultSpacing.md,
                                          vertical: DocVaultSpacing.xs,
                                        ),
                                        decoration: BoxDecoration(
                                          color: statusStyle.background,
                                          borderRadius: BorderRadius.circular(
                                            DocVaultRadii.full,
                                          ),
                                        ),
                                        child: Text(
                                          statusText,
                                          style: DocVaultTypography.labelMd(
                                            color: statusStyle.foreground,
                                            tabular: true,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                if (refNumber != null &&
                                    refNumber.isNotEmpty) ...[
                                  const SizedBox(height: DocVaultSpacing.md),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: DocVaultSpacing.md,
                                      vertical: DocVaultSpacing.xs,
                                    ),
                                    decoration: BoxDecoration(
                                      color: DocVaultColors.surfaceMuted,
                                      borderRadius: BorderRadius.circular(
                                        DocVaultRadii.md,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            refNumber,
                                            style: DocVaultTypography.titleMd(
                                              tabular: true,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(
                                          width: DocVaultSpacing.sm,
                                        ),
                                        Material(
                                          color: DocVaultColors.surface,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              DocVaultRadii.md,
                                            ),
                                            side: const BorderSide(
                                              color: DocVaultColors.outline,
                                            ),
                                          ),
                                          child: InkWell(
                                            onTap: () => _copyRef(refNumber),
                                            borderRadius: BorderRadius.circular(
                                              DocVaultRadii.md,
                                            ),
                                            child: ConstrainedBox(
                                              constraints: const BoxConstraints(
                                                minHeight: DocVaultSpacing
                                                    .minTouchTarget,
                                              ),
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal:
                                                      DocVaultSpacing.md,
                                                  vertical: DocVaultSpacing.xs,
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    const Icon(
                                                      Icons
                                                          .content_copy_rounded,
                                                      size: 16,
                                                      color: DocVaultColors
                                                          .primary,
                                                    ),
                                                    const SizedBox(
                                                      width: DocVaultSpacing.xs,
                                                    ),
                                                    Text(
                                                      'Copy',
                                                      style: DocVaultTypography
                                                          .labelMd(),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: DocVaultSpacing.lg),
                        ],

                        // Offline File Canvas
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              color: DocVaultColors.surface,
                              borderRadius:
                                  BorderRadius.circular(DocVaultRadii.lg),
                              border: Border.all(color: DocVaultColors.outline),
                              boxShadow: DocVaultShadows.softShadow,
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: !fileExists
                                ? _MissingFileView(onEdit: _editDocument)
                                : _document.isPdf
                                    ? PdfViewer.file(
                                        _document.filePath,
                                        params: const PdfViewerParams(
                                          backgroundColor:
                                              DocVaultColors.surface,
                                        ),
                                      )
                                    : InteractiveViewer(
                                        minScale: 0.8,
                                        maxScale: 5.0,
                                        child: Center(
                                          child: Image.file(
                                            File(_document.filePath),
                                            fit: BoxFit.contain,
                                            errorBuilder:
                                                (context, error, stackTrace) =>
                                                    _MissingFileView(
                                              onEdit: _editDocument,
                                            ),
                                          ),
                                        ),
                                      ),
                          ),
                        ),
                      ],
                    ),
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

class _ViewerIconButton extends StatelessWidget {
  const _ViewerIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.iconColor = DocVaultColors.onSurface,
    this.backgroundColor = DocVaultColors.surfaceMuted,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color iconColor;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: Material(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(DocVaultRadii.md),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(DocVaultRadii.md),
            child: SizedBox(
              width: DocVaultSpacing.minTouchTarget,
              height: DocVaultSpacing.minTouchTarget,
              child: Icon(icon, size: 22, color: iconColor),
            ),
          ),
        ),
      ),
    );
  }
}

class _MissingFileView extends StatelessWidget {
  const _MissingFileView({required this.onEdit});

  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(DocVaultSpacing.xl),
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
                Icons.description_outlined,
                size: 32,
                color: DocVaultColors.primary,
              ),
            ),
            const SizedBox(height: DocVaultSpacing.md),
            Text(
              'Offline file unavailable',
              style: DocVaultTypography.titleMd(),
            ),
            const SizedBox(height: DocVaultSpacing.xs),
            Text(
              'Tap Edit above to attach a replacement PDF or photo.',
              style: DocVaultTypography.bodySm(),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: DocVaultSpacing.lg),
            FilledButton.icon(
              onPressed: onEdit,
              style: FilledButton.styleFrom(
                backgroundColor: DocVaultColors.primary,
                foregroundColor: DocVaultColors.onPrimary,
                minimumSize: const Size(140, DocVaultSpacing.minTouchTarget),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(DocVaultRadii.md),
                ),
              ),
              icon: const Icon(Icons.upload_file_outlined, size: 18),
              label: Text('Replace', style: DocVaultTypography.labelLg()),
            ),
          ],
        ),
      ),
    );
  }
}

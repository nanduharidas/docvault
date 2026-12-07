import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../app/theme.dart';
import '../models/document_item.dart';
import '../providers/vault_providers.dart';
import '../services/file_vault_service.dart';

/// Modal bottom sheet for adding or editing a document (`Upload Document Sheet` in docs/DESIGN.md).
class UploadDocumentSheet extends ConsumerStatefulWidget {
  const UploadDocumentSheet({
    super.key,
    this.initialDocument,
  });

  final DocumentItem? initialDocument;

  static Future<DocumentItem?> show(
    BuildContext context, {
    DocumentItem? initialDocument,
  }) {
    return showModalBottomSheet<DocumentItem>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: DocVaultColors.scrim.withValues(alpha: 0.45),
      useSafeArea: true,
      builder: (_) => UploadDocumentSheet(initialDocument: initialDocument),
    );
  }

  @override
  ConsumerState<UploadDocumentSheet> createState() =>
      _UploadDocumentSheetState();
}

class _UploadDocumentSheetState extends ConsumerState<UploadDocumentSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _refController;
  late final FocusNode _nameFocus;
  late final FocusNode _refFocus;

  late DocumentTypePreset _selectedPreset;
  String? _selectedSourcePath;
  String? _selectedFileName;
  String _selectedFileType = 'pdf';
  int? _selectedFileSize;

  bool _hasExpiry = false;
  DateTime _expiryDate = DateTime.now().add(const Duration(days: 180));
  int _reminderDays = 15;
  bool _nameEditedManually = false;
  bool _isSaving = false;
  String? _errorMessage;

  bool get _isEditing => widget.initialDocument != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.initialDocument;

    _selectedPreset = existing != null
        ? kDocumentTypePresets.firstWhere(
            (preset) => preset.label == existing.docType,
            orElse: () => kDocumentTypePresets.last,
          )
        : kDocumentTypePresets[1]; // Default to Pollution (PUC) per Stitch spec

    _nameController = TextEditingController(
      text: existing?.title ?? _selectedPreset.suggestedTitle,
    );
    _refController = TextEditingController(text: existing?.refNumber ?? '');
    _nameFocus = FocusNode()..addListener(() => setState(() {}));
    _refFocus = FocusNode()..addListener(() => setState(() {}));

    if (existing != null) {
      _nameEditedManually = true;
      _selectedSourcePath = existing.filePath;
      _selectedFileName = p.basename(existing.filePath);
      _selectedFileType = existing.fileType;
      _hasExpiry = existing.expiryDate != null;
      if (existing.expiryDate != null) {
        _expiryDate = existing.expiryDate!;
      }
      _reminderDays = existing.reminderDays == 30 ? 30 : 15;
      _loadExistingFileSize(existing.filePath);
    }
  }

  Future<void> _loadExistingFileSize(String path) async {
    final file = File(path);
    if (await file.exists()) {
      final length = await file.length();
      if (mounted) {
        setState(() => _selectedFileSize = length);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _refController.dispose();
    _nameFocus.dispose();
    _refFocus.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    setState(() => _errorMessage = null);
    try {
      final picked =
          await ref.read(fileVaultServiceProvider).pickDocumentFile();
      if (picked == null || !mounted) return;
      setState(() {
        _selectedSourcePath = picked.sourcePath;
        _selectedFileName = picked.displayName;
        _selectedFileType = picked.fileType;
        _selectedFileSize = picked.sizeBytes;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = 'Could not open file picker: $e');
      }
    }
  }

  Future<void> _takePhoto() async {
    setState(() => _errorMessage = null);
    try {
      final picked =
          await ref.read(fileVaultServiceProvider).captureDocumentPhoto();
      if (picked == null || !mounted) return;
      setState(() {
        _selectedSourcePath = picked.sourcePath;
        _selectedFileName = picked.displayName;
        _selectedFileType = picked.fileType;
        _selectedFileSize = picked.sizeBytes;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = 'Could not open camera: $e');
      }
    }
  }

  Future<void> _pickExpiryDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiryDate,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 30),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: DocVaultColors.primary,
                  onPrimary: DocVaultColors.onPrimary,
                ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && mounted) {
      setState(() => _expiryDate = picked);
    }
  }

  Future<void> _save() async {
    final title = _nameController.text.trim();
    if (_selectedSourcePath == null || _selectedSourcePath!.isEmpty) {
      setState(() {
        _errorMessage = 'Please pick a PDF/image or take a photo first.';
      });
      return;
    }
    if (title.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter a document name.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final reminders = ref.read(reminderServiceProvider);
      if (_hasExpiry) {
        await reminders.requestPermissions();
      }

      final notifier = ref.read(allDocumentsProvider.notifier);
      final DocumentItem saved;

      if (_isEditing) {
        saved = await notifier.updateDocument(
          widget.initialDocument!,
          title: title,
          category: _selectedPreset.category,
          docType: _selectedPreset.label,
          refNumber: _refController.text.trim(),
          newSourceFilePath: _selectedSourcePath,
          newFileType: _selectedFileType,
          expiryDate: _hasExpiry ? _expiryDate : null,
          reminderDays: _reminderDays,
        );
      } else {
        saved = await notifier.addDocument(
          title: title,
          category: _selectedPreset.category,
          docType: _selectedPreset.label,
          refNumber: _refController.text.trim(),
          sourceFilePath: _selectedSourcePath!,
          fileType: _selectedFileType,
          expiryDate: _hasExpiry ? _expiryDate : null,
          reminderDays: _reminderDays,
        );
      }

      if (mounted) {
        Navigator.of(context).pop(saved);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorMessage = 'Failed to save document: $e';
        });
      }
    }
  }

  void _selectPreset(DocumentTypePreset preset) {
    final currentText = _nameController.text.trim();
    final wasSuggested = kDocumentTypePresets
        .any((item) => item.suggestedTitle == currentText);

    setState(() {
      _selectedPreset = preset;
      if (!_nameEditedManually || currentText.isEmpty || wasSuggested) {
        _nameController.text = preset.suggestedTitle;
        _nameEditedManually = false;
      }
    });
  }

  String _formatDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 448),
        child: Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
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
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Drag Handle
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
                          borderRadius:
                              BorderRadius.circular(DocVaultRadii.full),
                        ),
                      ),
                    ),
                  ),

                  // 1. Sheet Header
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
                          _isEditing ? 'Edit Document' : 'Add Document',
                          style: DocVaultTypography.headlineMd(),
                        ),
                        Material(
                          color: DocVaultColors.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(DocVaultRadii.md),
                            side:
                                const BorderSide(color: DocVaultColors.outline),
                          ),
                          child: InkWell(
                            onTap: _isSaving
                                ? null
                                : () => Navigator.of(context).pop(),
                            borderRadius:
                                BorderRadius.circular(DocVaultRadii.md),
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

                  // Form Body
                  Padding(
                    padding: const EdgeInsets.all(DocVaultSpacing.pageMargin),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // 2. Source Picker Row
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: _SourcePickerTile(
                                  icon: Icons.upload_file_outlined,
                                  label: 'Pick PDF / Image',
                                  background: DocVaultColors.primarySoft,
                                  foreground: DocVaultColors.onPrimarySoft,
                                  onTap: _isSaving ? null : _pickFile,
                                ),
                              ),
                              const SizedBox(width: DocVaultSpacing.md),
                              Expanded(
                                child: _SourcePickerTile(
                                  icon: Icons.photo_camera_outlined,
                                  label: 'Take Photo',
                                  background: DocVaultColors.surfaceMuted,
                                  foreground: DocVaultColors.onSurface,
                                  onTap: _isSaving ? null : _takePhoto,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Compact Selected File Preview Strip
                        if (_selectedSourcePath != null) ...[
                          const SizedBox(height: DocVaultSpacing.sm),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: DocVaultSpacing.md,
                              vertical: DocVaultSpacing.sm,
                            ),
                            decoration: BoxDecoration(
                              color: DocVaultColors.surfaceMuted,
                              borderRadius:
                                  BorderRadius.circular(DocVaultRadii.md),
                              border:
                                  Border.all(color: DocVaultColors.outline),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: DocVaultColors.surface,
                                    borderRadius: BorderRadius.circular(
                                      DocVaultRadii.sm,
                                    ),
                                    border: Border.all(
                                      color: DocVaultColors.outline,
                                    ),
                                  ),
                                  child: Icon(
                                    _selectedFileType == 'pdf'
                                        ? Icons.picture_as_pdf_outlined
                                        : Icons.image_outlined,
                                    size: 20,
                                    color: DocVaultColors.primary,
                                  ),
                                ),
                                const SizedBox(width: DocVaultSpacing.sm),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _selectedFileName ?? 'Selected file',
                                        style: DocVaultTypography.titleMd(),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        _selectedFileSize != null
                                            ? '${FileVaultService.formatFileSize(_selectedFileSize!)} · Ready offline'
                                            : 'Ready offline',
                                        style: DocVaultTypography.bodySm(
                                          tabular: true,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: DocVaultSpacing.sm),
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
                                    onTap: _isSaving ? null : _pickFile,
                                    borderRadius: BorderRadius.circular(
                                      DocVaultRadii.md,
                                    ),
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        minHeight:
                                            DocVaultSpacing.minTouchTarget,
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: DocVaultSpacing.md,
                                          vertical: DocVaultSpacing.xs,
                                        ),
                                        child: Center(
                                          child: Text(
                                            'Replace',
                                            style:
                                                DocVaultTypography.labelMd(),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        const SizedBox(height: DocVaultSpacing.lg),

                        // 3. Document Type Chips
                        Text(
                          'Document Type',
                          style: DocVaultTypography.labelMd(),
                        ),
                        const SizedBox(height: DocVaultSpacing.xs),
                        Wrap(
                          spacing: DocVaultSpacing.sm,
                          runSpacing: DocVaultSpacing.sm,
                          children: kDocumentTypePresets.map((preset) {
                            final active = preset.label == _selectedPreset.label;
                            return Material(
                              color: active
                                  ? DocVaultColors.primary
                                  : DocVaultColors.surfaceMuted,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  DocVaultRadii.full,
                                ),
                                side: active
                                    ? BorderSide.none
                                    : const BorderSide(
                                        color: DocVaultColors.outline,
                                      ),
                              ),
                              elevation: 0,
                              child: InkWell(
                                onTap: () => _selectPreset(preset),
                                borderRadius: BorderRadius.circular(
                                  DocVaultRadii.full,
                                ),
                                child: Container(
                                  constraints: const BoxConstraints(
                                    minHeight: DocVaultSpacing.minTouchTarget,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: DocVaultSpacing.md,
                                    vertical: DocVaultSpacing.xs,
                                  ),
                                  decoration: active
                                      ? const BoxDecoration(
                                          boxShadow: DocVaultShadows.softShadow,
                                        )
                                      : null,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        preset.label,
                                        style: DocVaultTypography.labelMd(
                                          color: active
                                              ? DocVaultColors.onPrimary
                                              : DocVaultColors.onSurfaceMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),

                        const SizedBox(height: DocVaultSpacing.md),

                        // Document Name Input
                        _LabeledTextField(
                          label: 'Document Name',
                          controller: _nameController,
                          focusNode: _nameFocus,
                          hintText: 'Enter document name',
                          onChanged: (_) => _nameEditedManually = true,
                        ),

                        const SizedBox(height: DocVaultSpacing.lg),

                        // 4. Optional Expiry Date Section
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: DocVaultSpacing.md,
                            vertical: DocVaultSpacing.sm,
                          ),
                          decoration: BoxDecoration(
                            color: DocVaultColors.surfaceMuted,
                            borderRadius:
                                BorderRadius.circular(DocVaultRadii.md),
                            border: Border.all(color: DocVaultColors.outline),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              InkWell(
                                onTap: () =>
                                    setState(() => _hasExpiry = !_hasExpiry),
                                borderRadius:
                                    BorderRadius.circular(DocVaultRadii.sm),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minHeight: DocVaultSpacing.minTouchTarget,
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Set Expiry Date',
                                        style: DocVaultTypography.titleMd(),
                                      ),
                                      _DocVaultSwitch(
                                        value: _hasExpiry,
                                        onChanged: (val) =>
                                            setState(() => _hasExpiry = val),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (_hasExpiry) ...[
                                const SizedBox(height: DocVaultSpacing.sm),
                                Container(
                                  padding: const EdgeInsets.only(
                                    top: DocVaultSpacing.md,
                                  ),
                                  decoration: const BoxDecoration(
                                    border: Border(
                                      top: BorderSide(
                                        color: DocVaultColors.outline,
                                      ),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Text(
                                        'Expiry Date',
                                        style: DocVaultTypography.labelMd(),
                                      ),
                                      const SizedBox(
                                        height: DocVaultSpacing.xs,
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
                                          onTap: _pickExpiryDate,
                                          borderRadius: BorderRadius.circular(
                                            DocVaultRadii.md,
                                          ),
                                          child: Container(
                                            constraints: const BoxConstraints(
                                              minHeight: DocVaultSpacing
                                                  .minTouchTarget,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: DocVaultSpacing.md,
                                              vertical: DocVaultSpacing.sm,
                                            ),
                                            child: Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Text(
                                                  _formatDate(_expiryDate),
                                                  style:
                                                      DocVaultTypography.bodyMd(
                                                    tabular: true,
                                                  ),
                                                ),
                                                const Icon(
                                                  Icons.calendar_today_outlined,
                                                  size: 18,
                                                  color: DocVaultColors
                                                      .onSurfaceMuted,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(
                                        height: DocVaultSpacing.md,
                                      ),
                                      Text(
                                        'Reminder Timing',
                                        style: DocVaultTypography.labelMd(),
                                      ),
                                      const SizedBox(
                                        height: DocVaultSpacing.xs,
                                      ),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: _ReminderChoiceButton(
                                              label: 'Remind 15 days before',
                                              selected: _reminderDays == 15,
                                              onTap: () => setState(
                                                () => _reminderDays = 15,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(
                                            width: DocVaultSpacing.sm,
                                          ),
                                          Expanded(
                                            child: _ReminderChoiceButton(
                                              label: 'Remind 30 days before',
                                              selected: _reminderDays == 30,
                                              onTap: () => setState(
                                                () => _reminderDays = 30,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),

                        const SizedBox(height: DocVaultSpacing.lg),

                        // 5. Optional Reference / ID Number Field
                        _LabeledTextField(
                          label: 'Policy / Vehicle / Certificate No. (Optional)',
                          controller: _refController,
                          focusNode: _refFocus,
                          hintText: 'e.g., KL-11-AB-1234 or Policy ID',
                          tabular: true,
                        ),

                        if (_errorMessage != null) ...[
                          const SizedBox(height: DocVaultSpacing.md),
                          Container(
                            padding: const EdgeInsets.all(DocVaultSpacing.md),
                            decoration: BoxDecoration(
                              color: DocVaultColors.expired,
                              borderRadius:
                                  BorderRadius.circular(DocVaultRadii.md),
                            ),
                            child: Text(
                              _errorMessage!,
                              style: DocVaultTypography.labelMd(
                                color: DocVaultColors.onExpired,
                              ),
                            ),
                          ),
                        ],

                        const SizedBox(height: DocVaultSpacing.lg),

                        // 6. Primary Footer CTA
                        Container(
                          decoration: const BoxDecoration(
                            boxShadow: DocVaultShadows.softShadow,
                          ),
                          child: Material(
                            color: DocVaultColors.primary,
                            borderRadius:
                                BorderRadius.circular(DocVaultRadii.md),
                            child: InkWell(
                              onTap: _isSaving ? null : _save,
                              borderRadius:
                                  BorderRadius.circular(DocVaultRadii.md),
                              child: Container(
                                constraints: const BoxConstraints(
                                  minHeight: DocVaultSpacing.minTouchTarget,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: DocVaultSpacing.xl,
                                  vertical: DocVaultSpacing.md,
                                ),
                                alignment: Alignment.center,
                                child: _isSaving
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.2,
                                          color: DocVaultColors.onPrimary,
                                        ),
                                      )
                                    : Text(
                                        _isEditing
                                            ? 'Update Document'
                                            : 'Save Document',
                                        style: DocVaultTypography.labelLg(),
                                      ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: DocVaultSpacing.sm),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SourcePickerTile extends StatelessWidget {
  const _SourcePickerTile({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(DocVaultRadii.md),
        side: const BorderSide(color: DocVaultColors.outline),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(DocVaultRadii.md),
        child: Container(
          constraints: const BoxConstraints(
            minHeight: DocVaultSpacing.minTouchTarget,
          ),
          padding: const EdgeInsets.all(DocVaultSpacing.md),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 24, color: foreground),
              const SizedBox(height: DocVaultSpacing.xs),
              Text(
                label,
                style: DocVaultTypography.labelMd(color: foreground),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LabeledTextField extends StatelessWidget {
  const _LabeledTextField({
    required this.label,
    required this.controller,
    required this.focusNode,
    required this.hintText,
    this.tabular = false,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final FocusNode focusNode;
  final String hintText;
  final bool tabular;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final isFocused = focusNode.hasFocus;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: DocVaultTypography.labelMd()),
        const SizedBox(height: DocVaultSpacing.xs),
        TextField(
          controller: controller,
          focusNode: focusNode,
          onChanged: onChanged,
          style: DocVaultTypography.bodyMd(tabular: tabular),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: DocVaultTypography.bodyMd(
              color: DocVaultColors.onSurfaceMuted,
            ),
            filled: true,
            fillColor: isFocused
                ? DocVaultColors.surface
                : DocVaultColors.surfaceMuted,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: DocVaultSpacing.md,
              vertical: DocVaultSpacing.md,
            ),
            constraints: const BoxConstraints(
              minHeight: DocVaultSpacing.minTouchTarget,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(DocVaultRadii.md),
              borderSide: const BorderSide(color: DocVaultColors.outline),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(DocVaultRadii.md),
              borderSide: const BorderSide(
                color: DocVaultColors.primary,
                width: 2,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DocVaultSwitch extends StatelessWidget {
  const _DocVaultSwitch({
    required this.value,
    required this.onChanged,
  });

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: value,
      label: 'Set Expiry Date',
      child: GestureDetector(
        onTap: () => onChanged(!value),
        child: AnimatedContainer(
          duration: DocVaultMotion.tactilePress,
          curve: Curves.easeOut,
          width: 56,
          height: 32,
          padding: const EdgeInsets.all(DocVaultSpacing.xs),
          decoration: BoxDecoration(
            color: value ? DocVaultColors.primary : DocVaultColors.surface,
            borderRadius: BorderRadius.circular(DocVaultRadii.full),
            border: value
                ? null
                : Border.all(color: DocVaultColors.outline),
          ),
          child: AnimatedAlign(
            duration: DocVaultMotion.tactilePress,
            curve: Curves.easeOut,
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: value
                    ? DocVaultColors.onPrimary
                    : DocVaultColors.onSurfaceMuted,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ReminderChoiceButton extends StatelessWidget {
  const _ReminderChoiceButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? DocVaultColors.primary : DocVaultColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(DocVaultRadii.md),
        side: selected
            ? BorderSide.none
            : const BorderSide(color: DocVaultColors.outline),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(DocVaultRadii.md),
        child: Container(
          constraints: const BoxConstraints(
            minHeight: DocVaultSpacing.minTouchTarget,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: DocVaultSpacing.sm,
            vertical: DocVaultSpacing.sm,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: DocVaultTypography.labelMd(
              color: selected
                  ? DocVaultColors.onPrimary
                  : DocVaultColors.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/foundation.dart';

/// Top-level document categories matching the DocVault design specification.
enum DocumentCategory {
  vehicle('vehicle', 'Vehicle'),
  insurance('insurance', 'Insurance'),
  education('education', 'Education'),
  idsAndOther('ids_other', 'IDs & Other');

  const DocumentCategory(this.storageKey, this.label);

  final String storageKey;
  final String label;

  static DocumentCategory fromStorageKey(String? key) {
    return DocumentCategory.values.firstWhere(
      (c) => c.storageKey == key,
      orElse: () => DocumentCategory.idsAndOther,
    );
  }
}

/// Expiry health state for a stored document.
enum ExpiryStatus {
  expired,
  expiringSoon,
  valid,
  none,
}

/// Preset document types shown as selectable chips in the Upload Document Sheet.
@immutable
class DocumentTypePreset {
  const DocumentTypePreset({
    required this.label,
    required this.category,
    required this.suggestedTitle,
  });

  final String label;
  final DocumentCategory category;
  final String suggestedTitle;
}

const List<DocumentTypePreset> kDocumentTypePresets = [
  DocumentTypePreset(
    label: 'RC',
    category: DocumentCategory.vehicle,
    suggestedTitle: 'Bike RC',
  ),
  DocumentTypePreset(
    label: 'Pollution (PUC)',
    category: DocumentCategory.vehicle,
    suggestedTitle: 'Honda Activa PUC',
  ),
  DocumentTypePreset(
    label: 'Driving Licence',
    category: DocumentCategory.idsAndOther,
    suggestedTitle: 'Driving Licence',
  ),
  DocumentTypePreset(
    label: 'Vehicle Insurance',
    category: DocumentCategory.insurance,
    suggestedTitle: 'Vehicle Insurance Policy',
  ),
  DocumentTypePreset(
    label: 'Health Insurance',
    category: DocumentCategory.insurance,
    suggestedTitle: 'Star Health Family Policy',
  ),
  DocumentTypePreset(
    label: 'School Certificate',
    category: DocumentCategory.education,
    suggestedTitle: 'Class 12 Marks Card',
  ),
  DocumentTypePreset(
    label: 'Other',
    category: DocumentCategory.idsAndOther,
    suggestedTitle: 'Personal Document',
  ),
];

/// Immutable model representing a locally stored document in DocVault.
@immutable
class DocumentItem {
  const DocumentItem({
    this.id,
    required this.title,
    required this.category,
    required this.docType,
    this.refNumber,
    required this.filePath,
    required this.fileType,
    this.expiryDate,
    this.reminderDays = 15,
    this.isPinned = false,
    required this.createdAt,
  });

  final int? id;
  final String title;
  final DocumentCategory category;
  final String docType;
  final String? refNumber;
  final String filePath;
  final String fileType; // 'pdf' or 'image'
  final DateTime? expiryDate;
  final int reminderDays; // 15 or 30
  final bool isPinned;
  final DateTime createdAt;

  bool get isPdf => fileType.toLowerCase() == 'pdf';

  /// Whole calendar days remaining until [expiryDate] from [referenceDate].
  int? daysUntilExpiry([DateTime? referenceDate]) {
    final expiry = expiryDate;
    if (expiry == null) return null;
    final now = referenceDate ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final expiryDay = DateTime(expiry.year, expiry.month, expiry.day);
    return expiryDay.difference(today).inDays;
  }

  /// Evaluates whether the document is expired, expiring within 30 days, valid, or non-expiring.
  ExpiryStatus expiryStatus([DateTime? referenceDate]) {
    final days = daysUntilExpiry(referenceDate);
    if (days == null) return ExpiryStatus.none;
    if (days < 0) return ExpiryStatus.expired;
    if (days <= 30) return ExpiryStatus.expiringSoon;
    return ExpiryStatus.valid;
  }

  /// Human-readable semantic status badge label using concise tabular countdowns.
  String? statusLabel([DateTime? referenceDate]) {
    final days = daysUntilExpiry(referenceDate);
    if (days == null) return null;
    if (days < 0) return 'Expired';
    if (days == 0) return 'Expires today';
    if (days <= 30) return 'Expires in ${days}d';
    return 'Valid · ${_formatGroupedInt(days)}d left';
  }

  /// Lower values sort earlier so expired and expiring-soon items surface at the top.
  int sortPriority([DateTime? referenceDate]) {
    switch (expiryStatus(referenceDate)) {
      case ExpiryStatus.expired:
        return 0;
      case ExpiryStatus.expiringSoon:
        return 1;
      case ExpiryStatus.valid:
        return 2;
      case ExpiryStatus.none:
        return 3;
    }
  }

  static String _formatGroupedInt(int value) {
    final digits = value.toString();
    if (digits.length <= 3) return digits;
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      if (i > 0 && remaining % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  DocumentItem copyWith({
    int? id,
    String? title,
    DocumentCategory? category,
    String? docType,
    String? refNumber,
    bool clearRefNumber = false,
    String? filePath,
    String? fileType,
    DateTime? expiryDate,
    bool clearExpiryDate = false,
    int? reminderDays,
    bool? isPinned,
    DateTime? createdAt,
  }) {
    return DocumentItem(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      docType: docType ?? this.docType,
      refNumber: clearRefNumber ? null : (refNumber ?? this.refNumber),
      filePath: filePath ?? this.filePath,
      fileType: fileType ?? this.fileType,
      expiryDate: clearExpiryDate ? null : (expiryDate ?? this.expiryDate),
      reminderDays: reminderDays ?? this.reminderDays,
      isPinned: isPinned ?? this.isPinned,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'category': category.storageKey,
      'doc_type': docType,
      'ref_number': (refNumber == null || refNumber!.trim().isEmpty)
          ? null
          : refNumber!.trim(),
      'file_path': filePath,
      'file_type': fileType,
      'expiry_date': expiryDate?.millisecondsSinceEpoch,
      'reminder_days': reminderDays,
      'is_pinned': isPinned ? 1 : 0,
      'created_at': createdAt.millisecondsSinceEpoch,
    };
  }

  factory DocumentItem.fromMap(Map<String, Object?> map) {
    final expiryMs = map['expiry_date'] as int?;
    return DocumentItem(
      id: map['id'] as int?,
      title: map['title'] as String? ?? '',
      category: DocumentCategory.fromStorageKey(map['category'] as String?),
      docType: map['doc_type'] as String? ?? 'Other',
      refNumber: map['ref_number'] as String?,
      filePath: map['file_path'] as String? ?? '',
      fileType: map['file_type'] as String? ?? 'pdf',
      expiryDate: expiryMs != null
          ? DateTime.fromMillisecondsSinceEpoch(expiryMs)
          : null,
      reminderDays: map['reminder_days'] as int? ?? 15,
      isPinned: (map['is_pinned'] as int? ?? 0) == 1,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        map['created_at'] as int? ?? DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  Map<String, dynamic> toBackupJson(String archiveFileName) {
    return {
      'title': title,
      'category': category.storageKey,
      'docType': docType,
      'refNumber': refNumber,
      'archiveFileName': archiveFileName,
      'fileType': fileType,
      'expiryDate': expiryDate?.toIso8601String(),
      'reminderDays': reminderDays,
      'isPinned': isPinned,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory DocumentItem.fromBackupJson(
    Map<String, dynamic> json,
    String restoredFilePath,
  ) {
    final expiryRaw = json['expiryDate'] as String?;
    final createdRaw = json['createdAt'] as String?;
    return DocumentItem(
      title: json['title'] as String? ?? 'Restored Document',
      category: DocumentCategory.fromStorageKey(json['category'] as String?),
      docType: json['docType'] as String? ?? 'Other',
      refNumber: json['refNumber'] as String?,
      filePath: restoredFilePath,
      fileType: json['fileType'] as String? ?? 'pdf',
      expiryDate: expiryRaw != null ? DateTime.tryParse(expiryRaw) : null,
      reminderDays: (json['reminderDays'] as num?)?.toInt() ?? 15,
      isPinned: json['isPinned'] as bool? ?? false,
      createdAt: (createdRaw != null ? DateTime.tryParse(createdRaw) : null) ??
          DateTime.now(),
    );
  }
}

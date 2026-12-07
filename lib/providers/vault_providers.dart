import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/document_item.dart';
import '../services/database_service.dart';
import '../services/file_vault_service.dart';
import '../services/reminder_service.dart';

final databaseServiceProvider = Provider<DatabaseService>((ref) {
  return DatabaseService.instance;
});

final fileVaultServiceProvider = Provider<FileVaultService>((ref) {
  return FileVaultService.instance;
});

final reminderServiceProvider = Provider<ReminderService>((ref) {
  return ReminderService.instance;
});

class SearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String value) => state = value;

  void clear() => state = '';
}

final searchQueryProvider = NotifierProvider<SearchQueryNotifier, String>(
  SearchQueryNotifier.new,
);

class SelectedCategoryNotifier extends Notifier<DocumentCategory?> {
  @override
  DocumentCategory? build() => null;

  void select(DocumentCategory? category) => state = category;
}

final selectedCategoryProvider =
    NotifierProvider<SelectedCategoryNotifier, DocumentCategory?>(
  SelectedCategoryNotifier.new,
);

class VaultLockedNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void lock() => state = true;

  void unlock() => state = false;
}

final vaultLockedProvider = NotifierProvider<VaultLockedNotifier, bool>(
  VaultLockedNotifier.new,
);

/// Holds all persisted documents sorted by expiry urgency, and exposes CRUD actions.
class AllDocumentsNotifier extends AsyncNotifier<List<DocumentItem>> {
  @override
  Future<List<DocumentItem>> build() async {
    final db = ref.read(databaseServiceProvider);
    return db.getAllDocuments();
  }

  Future<void> refresh() async {
    final db = ref.read(databaseServiceProvider);
    state = AsyncData(await db.getAllDocuments());
  }

  Future<DocumentItem> addDocument({
    required String title,
    required DocumentCategory category,
    required String docType,
    String? refNumber,
    required String sourceFilePath,
    required String fileType,
    DateTime? expiryDate,
    int reminderDays = 15,
    bool isPinned = false,
  }) async {
    final files = ref.read(fileVaultServiceProvider);
    final db = ref.read(databaseServiceProvider);
    final reminders = ref.read(reminderServiceProvider);

    final savedPath = await files.copyFileToVault(
      sourceFilePath,
      preferredFileName: '$title.${fileType == 'pdf' ? 'pdf' : 'jpg'}',
    );

    final draft = DocumentItem(
      title: title.trim(),
      category: category,
      docType: docType,
      refNumber: refNumber?.trim().isEmpty == true ? null : refNumber?.trim(),
      filePath: savedPath,
      fileType: fileType,
      expiryDate: expiryDate,
      reminderDays: reminderDays,
      isPinned: isPinned,
      createdAt: DateTime.now(),
    );

    final inserted = await db.insertDocument(draft);
    await reminders.scheduleReminder(inserted);
    await refresh();
    return inserted;
  }

  Future<DocumentItem> updateDocument(
    DocumentItem existing, {
    required String title,
    required DocumentCategory category,
    required String docType,
    String? refNumber,
    String? newSourceFilePath,
    String? newFileType,
    DateTime? expiryDate,
    int reminderDays = 15,
  }) async {
    final files = ref.read(fileVaultServiceProvider);
    final db = ref.read(databaseServiceProvider);
    final reminders = ref.read(reminderServiceProvider);

    var finalPath = existing.filePath;
    var finalType = existing.fileType;

    if (newSourceFilePath != null && newSourceFilePath != existing.filePath) {
      finalType = newFileType ?? existing.fileType;
      finalPath = await files.copyFileToVault(
        newSourceFilePath,
        preferredFileName: '$title.${finalType == 'pdf' ? 'pdf' : 'jpg'}',
      );
      await files.deleteVaultFile(existing.filePath);
    }

    final updated = existing.copyWith(
      title: title.trim(),
      category: category,
      docType: docType,
      refNumber: refNumber?.trim().isEmpty == true ? null : refNumber?.trim(),
      clearRefNumber: refNumber == null || refNumber.trim().isEmpty,
      filePath: finalPath,
      fileType: finalType,
      expiryDate: expiryDate,
      clearExpiryDate: expiryDate == null,
      reminderDays: reminderDays,
    );

    await db.updateDocument(updated);
    if (updated.expiryDate != null) {
      await reminders.scheduleReminder(updated);
    } else if (updated.id != null) {
      await reminders.cancelReminder(updated.id!);
    }

    await refresh();
    return updated;
  }

  Future<void> togglePin(DocumentItem item) async {
    final id = item.id;
    if (id == null) return;
    final db = ref.read(databaseServiceProvider);
    await db.togglePin(id);
    await refresh();
  }

  Future<void> deleteDocument(DocumentItem item) async {
    final id = item.id;
    if (id == null) return;
    final db = ref.read(databaseServiceProvider);
    final files = ref.read(fileVaultServiceProvider);
    final reminders = ref.read(reminderServiceProvider);

    await reminders.cancelReminder(id);
    await db.deleteDocument(id);
    await files.deleteVaultFile(item.filePath);
    await refresh();
  }

  Future<int> restoreFromBackup() async {
    final files = ref.read(fileVaultServiceProvider);
    final db = ref.read(databaseServiceProvider);
    final reminders = ref.read(reminderServiceProvider);

    final restored = await files.restoreBackupZip();
    if (restored == null) return -1;

    final previous = await db.getAllDocuments();
    for (final oldDoc in previous) {
      await files.deleteVaultFile(oldDoc.filePath);
    }

    await reminders.cancelAllReminders();
    final inserted = await db.replaceAllDocuments(restored);
    for (final doc in inserted) {
      await reminders.scheduleReminder(doc);
    }

    state = AsyncData(inserted);
    return inserted.length;
  }
}

final allDocumentsProvider =
    AsyncNotifierProvider<AllDocumentsNotifier, List<DocumentItem>>(
  AllDocumentsNotifier.new,
);

/// Live search + category-filtered query backed by SQLite and urgency sorting.
final filteredDocumentsProvider =
    FutureProvider<List<DocumentItem>>((ref) async {
  // Re-run whenever documents mutate, search query changes, or category changes.
  ref.watch(allDocumentsProvider);
  final query = ref.watch(searchQueryProvider);
  final category = ref.watch(selectedCategoryProvider);
  final db = ref.read(databaseServiceProvider);
  return db.queryDocuments(searchQuery: query, category: category);
});

/// Up to 3 pinned documents shown in the Vault Home Pinned Quick-Access Strip.
final pinnedDocumentsProvider = Provider<List<DocumentItem>>((ref) {
  final allAsync = ref.watch(allDocumentsProvider);
  return switch (allAsync) {
    AsyncData(:final value) =>
      value.where((d) => d.isPinned).take(3).toList(),
    _ => const [],
  };
});

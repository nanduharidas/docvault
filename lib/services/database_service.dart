import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/document_item.dart';

/// Offline SQLite persistence layer for DocVault documents.
class DatabaseService {
  DatabaseService._();

  static final DatabaseService instance = DatabaseService._();

  static const String _dbName = 'docvault.db';
  static const int _dbVersion = 1;
  static const String _tableName = 'documents';

  Database? _database;

  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbDir = await getDatabasesPath();
    final dbPath = p.join(dbDir, _dbName);

    return openDatabase(
      dbPath,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_tableName (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            category TEXT NOT NULL,
            doc_type TEXT NOT NULL,
            ref_number TEXT,
            file_path TEXT NOT NULL,
            file_type TEXT NOT NULL,
            expiry_date INTEGER,
            reminder_days INTEGER NOT NULL DEFAULT 15,
            is_pinned INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL
          )
        ''');
        await db.execute(
          'CREATE INDEX idx_documents_category ON $_tableName(category)',
        );
        await db.execute(
          'CREATE INDEX idx_documents_expiry ON $_tableName(expiry_date)',
        );
      },
    );
  }

  Future<DocumentItem> insertDocument(DocumentItem item) async {
    final db = await database;
    final id = await db.insert(
      _tableName,
      item.copyWith(id: null).toMap()..remove('id'),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return item.copyWith(id: id);
  }

  Future<DocumentItem> updateDocument(DocumentItem item) async {
    if (item.id == null) {
      throw ArgumentError('Cannot update a DocumentItem without an id.');
    }
    final db = await database;
    await db.update(
      _tableName,
      item.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [item.id],
    );
    return item;
  }

  Future<void> deleteDocument(int id) async {
    final db = await database;
    await db.delete(
      _tableName,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<DocumentItem?> getDocumentById(int id) async {
    final db = await database;
    final rows = await db.query(
      _tableName,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return DocumentItem.fromMap(rows.first);
  }

  Future<DocumentItem> togglePin(int id) async {
    final existing = await getDocumentById(id);
    if (existing == null) {
      throw StateError('Document $id not found.');
    }
    final updated = existing.copyWith(isPinned: !existing.isPinned);
    return updateDocument(updated);
  }

  Future<List<DocumentItem>> getAllDocuments() async {
    return queryDocuments();
  }

  /// Queries documents with live search across title, type, and reference number,
  /// optional category filter, and automatic priority sorting (expired & expiring soon first).
  Future<List<DocumentItem>> queryDocuments({
    String searchQuery = '',
    DocumentCategory? category,
  }) async {
    final db = await database;
    final whereClauses = <String>[];
    final whereArgs = <Object?>[];

    if (category != null) {
      whereClauses.add('category = ?');
      whereArgs.add(category.storageKey);
    }

    final normalizedQuery = searchQuery.trim().toLowerCase();
    if (normalizedQuery.isNotEmpty) {
      final like = '%$normalizedQuery%';
      whereClauses.add(
        '(LOWER(title) LIKE ? OR LOWER(doc_type) LIKE ? OR LOWER(COALESCE(ref_number, "")) LIKE ?)',
      );
      whereArgs.addAll([like, like, like]);
    }

    final rows = await db.query(
      _tableName,
      where: whereClauses.isEmpty ? null : whereClauses.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
    );

    final items = rows.map(DocumentItem.fromMap).toList();
    return sortDocumentsByUrgency(items);
  }

  /// Replaces all stored document rows inside a transaction (used during .zip restore).
  Future<List<DocumentItem>> replaceAllDocuments(
    List<DocumentItem> items,
  ) async {
    final db = await database;
    final inserted = <DocumentItem>[];
    await db.transaction((txn) async {
      await txn.delete(_tableName);
      for (final item in items) {
        final id = await txn.insert(
          _tableName,
          item.copyWith(id: null).toMap()..remove('id'),
        );
        inserted.add(item.copyWith(id: id));
      }
    });
    return sortDocumentsByUrgency(inserted);
  }

  /// Sorts documents so expired and expiring-soon items always appear at the top,
  /// followed by valid documents (soonest expiry first), then non-expiring items
  /// (pinned first, then newest first).
  static List<DocumentItem> sortDocumentsByUrgency(
    List<DocumentItem> items, [
    DateTime? referenceDate,
  ]) {
    final now = referenceDate ?? DateTime.now();
    final sorted = List<DocumentItem>.from(items);
    sorted.sort((a, b) {
      final priorityCompare =
          a.sortPriority(now).compareTo(b.sortPriority(now));
      if (priorityCompare != 0) return priorityCompare;

      if (a.expiryDate != null && b.expiryDate != null) {
        final expiryCompare = a.expiryDate!.compareTo(b.expiryDate!);
        if (expiryCompare != 0) return expiryCompare;
      }

      if (a.isPinned != b.isPinned) {
        return a.isPinned ? -1 : 1;
      }

      return b.createdAt.compareTo(a.createdAt);
    });
    return sorted;
  }
}

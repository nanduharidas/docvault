import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/document_item.dart';

/// Temporary representation of a user-selected file prior to saving into the vault.
class PickedVaultFile {
  const PickedVaultFile({
    required this.sourcePath,
    required this.displayName,
    required this.fileType,
    required this.sizeBytes,
  });

  final String sourcePath;
  final String displayName;
  final String fileType; // 'pdf' or 'image'
  final int sizeBytes;
}

/// Manages private offline file storage, camera/file ingestion, cleanup, and .zip backups.
class FileVaultService {
  FileVaultService._();

  static final FileVaultService instance = FileVaultService._();

  static const String _vaultFolderName = 'docvault_files';
  static const String _manifestFileName = 'manifest.json';

  final ImagePicker _imagePicker = ImagePicker();

  Future<Directory> getVaultDirectory() async {
    final appDir = await getApplicationDocumentsDirectory();
    final vaultDir = Directory(p.join(appDir.path, _vaultFolderName));
    if (!await vaultDir.exists()) {
      await vaultDir.create(recursive: true);
    }
    return vaultDir;
  }

  /// Opens the native file picker for PDFs and common image formats.
  Future<PickedVaultFile?> pickDocumentFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'png', 'jpg', 'jpeg', 'webp'],
      allowMultiple: false,
    );

    if (result == null || result.files.isEmpty) return null;
    final picked = result.files.first;
    final path = picked.path;
    if (path == null || path.isEmpty) return null;

    final file = File(path);
    if (!await file.exists()) return null;

    final ext = p.extension(path).toLowerCase();
    final fileType = ext == '.pdf' ? 'pdf' : 'image';
    final sizeBytes = await file.length();

    return PickedVaultFile(
      sourcePath: path,
      displayName: picked.name,
      fileType: fileType,
      sizeBytes: sizeBytes,
    );
  }

  /// Opens the device camera to snap a photo of a physical document.
  Future<PickedVaultFile?> captureDocumentPhoto() async {
    final photo = await _imagePicker.pickImage(
      source: ImageSource.camera,
      imageQuality: 90,
      preferredCameraDevice: CameraDevice.rear,
    );
    if (photo == null) return null;

    final file = File(photo.path);
    if (!await file.exists()) return null;

    final sizeBytes = await file.length();
    final name = photo.name.isNotEmpty
        ? photo.name
        : 'Photo_${DateTime.now().millisecondsSinceEpoch}.jpg';

    return PickedVaultFile(
      sourcePath: photo.path,
      displayName: name,
      fileType: 'image',
      sizeBytes: sizeBytes,
    );
  }

  /// Copies a picked or captured file into DocVault's private app directory.
  Future<String> copyFileToVault(
    String sourcePath, {
    String? preferredFileName,
  }) async {
    final sourceFile = File(sourcePath);
    if (!await sourceFile.exists()) {
      throw FileSystemException('Source document file not found.', sourcePath);
    }

    final vaultDir = await getVaultDirectory();
    final rawName = preferredFileName ?? p.basename(sourcePath);
    final sanitized = _sanitizeFileName(rawName);
    final ext = p.extension(sanitized).isNotEmpty
        ? p.extension(sanitized)
        : p.extension(sourcePath);
    final stem = p.basenameWithoutExtension(sanitized);
    final uniqueName =
        '${DateTime.now().millisecondsSinceEpoch}_${stem.isEmpty ? 'document' : stem}$ext';
    final targetPath = p.join(vaultDir.path, uniqueName);

    await sourceFile.copy(targetPath);
    return targetPath;
  }

  /// Deletes a stored document file if it resides inside the private vault directory.
  Future<void> deleteVaultFile(String filePath) async {
    if (filePath.isEmpty) return;
    final vaultDir = await getVaultDirectory();
    final normalizedVault = p.normalize(vaultDir.path);
    final normalizedTarget = p.normalize(filePath);
    if (!p.isWithin(normalizedVault, normalizedTarget)) return;

    final file = File(normalizedTarget);
    if (await file.exists()) {
      await file.delete();
    }
  }

  /// Exports all documents and metadata into a portable .zip archive in temp storage.
  Future<File> exportBackupZip(List<DocumentItem> documents) async {
    final archive = Archive();
    final manifestEntries = <Map<String, dynamic>>[];

    for (var i = 0; i < documents.length; i++) {
      final doc = documents[i];
      final sourceFile = File(doc.filePath);
      final baseName = _sanitizeFileName(p.basename(doc.filePath));
      final archiveFileName =
          '${i + 1}_${baseName.isEmpty ? 'document.${doc.isPdf ? 'pdf' : 'jpg'}' : baseName}';

      if (await sourceFile.exists()) {
        final bytes = await sourceFile.readAsBytes();
        archive.addFile(
          ArchiveFile.bytes('files/$archiveFileName', bytes),
        );
      }

      manifestEntries.add(doc.toBackupJson(archiveFileName));
    }

    final manifestPayload = jsonEncode({
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'documents': manifestEntries,
    });
    final manifestBytes = utf8.encode(manifestPayload);
    archive.addFile(ArchiveFile.bytes(_manifestFileName, manifestBytes));

    final List<int>? encodedZip = ZipEncoder().encode(archive);
    if (encodedZip == null) {
      throw StateError('Failed to encode backup archive.');
    }
    final tempDir = await getTemporaryDirectory();
    final now = DateTime.now();
    final stamp =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_'
        '${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}';
    final zipFile = File(p.join(tempDir.path, 'DocVault_Backup_$stamp.zip'));
    await zipFile.writeAsBytes(encodedZip, flush: true);
    return zipFile;
  }

  /// Picks and restores a previously exported DocVault .zip archive.
  /// Returns null if the user cancelled file selection.
  Future<List<DocumentItem>?> restoreBackupZip() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['zip'],
      allowMultiple: false,
    );

    if (result == null || result.files.isEmpty) return null;
    final pickedPath = result.files.first.path;
    if (pickedPath == null || pickedPath.isEmpty) return null;

    final zipFile = File(pickedPath);
    if (!await zipFile.exists()) return null;

    final zipBytes = await zipFile.readAsBytes();
    final archive = ZipDecoder().decodeBytes(zipBytes, verify: true);

    ArchiveFile? manifestFile;
    final archivedFiles = <String, List<int>>{};

    for (final entry in archive.files) {
      if (!entry.isFile) continue;
      final normalized = entry.name.replaceAll('\\', '/');
      if (normalized.contains('..')) continue;

      if (normalized == _manifestFileName) {
        manifestFile = entry;
      } else if (normalized.startsWith('files/')) {
        final name = normalized.substring('files/'.length);
        if (name.isNotEmpty && !name.contains('/')) {
          archivedFiles[name] = entry.content as List<int>;
        }
      }
    }

    if (manifestFile == null) {
      throw const FormatException('Invalid backup archive: missing manifest.json.');
    }

    final decodedJson =
        jsonDecode(utf8.decode(manifestFile.content as List<int>));
    if (decodedJson is! Map<String, dynamic> ||
        decodedJson['documents'] is! List) {
      throw const FormatException('Invalid backup archive structure.');
    }

    final vaultDir = await getVaultDirectory();
    final restoredItems = <DocumentItem>[];
    final timestamp = DateTime.now().millisecondsSinceEpoch;

    final entries = decodedJson['documents'] as List<dynamic>;
    for (var i = 0; i < entries.length; i++) {
      final raw = entries[i];
      if (raw is! Map<String, dynamic>) continue;

      final archiveFileName = raw['archiveFileName'] as String? ?? '';
      final safeName = _sanitizeFileName(archiveFileName);
      final fileBytes = archivedFiles[archiveFileName];
      if (safeName.isEmpty || fileBytes == null) continue;

      final targetPath = p.join(vaultDir.path, '${timestamp}_${i}_$safeName');
      await File(targetPath).writeAsBytes(fileBytes, flush: true);

      restoredItems.add(DocumentItem.fromBackupJson(raw, targetPath));
    }

    return restoredItems;
  }

  static String formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(0)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  static String _sanitizeFileName(String name) {
    final base = p.basename(name).trim();
    return base.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
  }
}

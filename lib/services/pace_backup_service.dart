import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Handles silent local JSON auto-backups and on-device receipt image storage.
class PaceLocalFiles {
  PaceLocalFiles._();

  static const backupFileName = 'pace_auto_backup.json';

  /// Returns the target directory for silent local backups.
  static Future<Directory> resolveBackupDir(String? customDir) async {
    if (customDir != null && customDir.trim().isNotEmpty) {
      final dir = Directory(customDir.trim());
      if (await dir.exists()) return dir;
    }
    final appDoc = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(appDoc.path, 'pace_backups'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Writes JSON backup silently to the configured local folder.
  static Future<String?> writeAutoBackup({
    required String jsonContent,
    String? customDir,
  }) async {
    try {
      final dir = await resolveBackupDir(customDir);
      final file = File(p.join(dir.path, backupFileName));
      await file.writeAsString(jsonContent, flush: true);
      return file.path;
    } catch (_) {
      return null;
    }
  }

  /// Reads the latest auto-backup JSON string if it exists.
  static Future<String?> readLatestAutoBackup({String? customDir}) async {
    try {
      final dir = await resolveBackupDir(customDir);
      final file = File(p.join(dir.path, backupFileName));
      if (!await file.exists()) return null;
      return await file.readAsString();
    } catch (_) {
      return null;
    }
  }

  /// Copies a picked receipt image into app-private storage so it persists offline.
  static Future<String?> persistReceiptImage(String sourcePath) async {
    try {
      final src = File(sourcePath);
      if (!await src.exists()) return null;
      final appDoc = await getApplicationDocumentsDirectory();
      final dir = Directory(p.join(appDoc.path, 'receipts'));
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      final ext = p.extension(sourcePath).isNotEmpty
          ? p.extension(sourcePath)
          : '.jpg';
      final dest = File(
        p.join(dir.path, 'rcpt_${DateTime.now().microsecondsSinceEpoch}$ext'),
      );
      await src.copy(dest.path);
      return dest.path;
    } catch (_) {
      return null;
    }
  }

  /// Deletes a receipt file safely if it lives inside Pace's storage.
  static Future<void> deleteReceiptIfExists(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final receipts = p.join(dir.path, 'receipts');
      if (p.dirname(p.normalize(path)) != receipts) return;
      final f = File(path);
      if (await f.exists()) {
        await f.delete();
      }
    } catch (_) {
      // Non-fatal cleanup.
    }
  }
}

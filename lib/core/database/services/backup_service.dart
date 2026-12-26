import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../app_database.dart';

class BackupService {
  const BackupService._();

  static Future<Uri?> createManualBackup({
    required AppDatabase database,
  }) async {
    final temporaryDirectory = await getTemporaryDirectory();
    final timestamp = DateTime.now().microsecondsSinceEpoch;
    final temporaryFile = File(
      p.join(temporaryDirectory.path, 'smart_budget_backup_$timestamp.sqlite'),
    );

    try {
      final escapedPath = temporaryFile.path.replaceAll("'", "''");

      // VACUUM INTO creates a consistent snapshot of the open SQLite database.
      await database.customStatement("VACUUM INTO '$escapedPath'");

      if (!await temporaryFile.exists()) {
        throw StateError('Le fichier de sauvegarde n’a pas été créé.');
      }

      final Uint8List bytes = await temporaryFile.readAsBytes();
      if (bytes.isEmpty) {
        throw StateError('Le fichier de sauvegarde est vide.');
      }

      final now = DateTime.now();
      final fileName = 'smart_budget_${now.year}'
          '${now.month.toString().padLeft(2, '0')}'
          '${now.day.toString().padLeft(2, '0')}_'
          '${now.hour.toString().padLeft(2, '0')}'
          '${now.minute.toString().padLeft(2, '0')}.sqlite';

      return await FilePicker.saveFile(
        dialogTitle: 'Enregistrer la sauvegarde Smart Budget',
        fileName: fileName,
        bytes: bytes,
        mimeType: 'application/vnd.sqlite3',
      );
    } finally {
      if (await temporaryFile.exists()) {
        await temporaryFile.delete();
      }
    }
  }
}

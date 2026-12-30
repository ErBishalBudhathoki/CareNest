import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';

/// Outcome of a save-to-device export.
class ExportSaveResult {
  /// Where the file was saved, or null when cancelled / failed.
  final String? path;
  final bool cancelled;
  final String? error;

  const ExportSaveResult({this.path, this.cancelled = false, this.error});

  bool get saved => path != null;
}

/// Minimal CSV export + save for the workforce optimization screens.
/// Exports open the system "Save to" picker (Storage Access Framework on
/// Android, document picker on iOS) — never the share sheet.
class WorkforceExportHelper {
  static String toCsv(List<String> headers, List<List<String>> rows) {
    String escape(String value) => '"${value.replaceAll('"', '""')}"';
    final lines = <String>[headers.map(escape).join(',')];
    for (final row in rows) {
      lines.add(row.map(escape).join(','));
    }
    return lines.join('\n');
  }

  /// True when a platform error means the user backed out of the save picker
  /// (or a second picker was opened while one is already active) rather than
  /// a real failure.
  static bool isPickerCancel(Object error) {
    if (error is! PlatformException) return false;
    final code = error.code.toLowerCase();
    final message = (error.message ?? '').toLowerCase();
    return code == 'cancel' ||
        code == 'cancelled' ||
        code == 'canceled' ||
        code == 'already_active' ||
        message.contains('cancel');
  }

  static Future<ExportSaveResult> _save({
    required String filename,
    required Uint8List bytes,
  }) async {
    final dot = filename.lastIndexOf('.');
    final ext = dot > 0 ? filename.substring(dot + 1).toLowerCase() : '';
    try {
      final path = await FilePicker.saveFile(
        dialogTitle: 'Save $filename',
        fileName: filename,
        type: ext.isNotEmpty ? FileType.custom : FileType.any,
        allowedExtensions: ext.isNotEmpty ? [ext] : null,
        bytes: bytes,
      );
      if (path == null) return const ExportSaveResult(cancelled: true);
      return ExportSaveResult(path: path);
    } on PlatformException catch (e) {
      if (isPickerCancel(e)) return const ExportSaveResult(cancelled: true);
      return ExportSaveResult(error: e.message ?? e.code);
    } catch (e) {
      return ExportSaveResult(error: e.toString());
    }
  }

  /// Opens the system "Save to" picker for a text file (CSV / JSON).
  static Future<ExportSaveResult> saveTextFile({
    required String filename,
    required String content,
  }) => _save(
    filename: filename,
    bytes: Uint8List.fromList(utf8.encode(content)),
  );

  /// Opens the system "Save to" picker for a binary file (PDF).
  static Future<ExportSaveResult> saveBytes({
    required String filename,
    required Uint8List bytes,
  }) => _save(filename: filename, bytes: bytes);

  static String fileTimestamp() {
    final now = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${now.year}${two(now.month)}${two(now.day)}-${two(now.hour)}${two(now.minute)}';
  }
}

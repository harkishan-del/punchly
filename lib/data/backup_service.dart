import 'dart:convert';
import 'dart:io';

import 'package:media_store_plus/media_store_plus.dart';
import 'package:path_provider/path_provider.dart';

import '../models/punch_event.dart';

const autoBackupFileName = 'punchly-backup.json';
const _mediaStoreAppFolder = 'Punchly';

/// The auto-backup lives in the public Download/Punchly folder via
/// MediaStore. This is OUTSIDE the app's sandbox, so it survives "Clear
/// data" and uninstall - the whole point of a real backup. No storage
/// permission needed on API 30+; MediaStore handles that.

/// Must be called once before any write/delete.
Future<void>? _initialization;
Future<void> initAutoBackup() => _initialization ??= _initializeMediaStore();
Future<void> _initializeMediaStore() async {
  await MediaStore.ensureInitialized();
  MediaStore.appFolder = _mediaStoreAppFolder;
}

/// Writes (overwrites) a single rolling backup file. Skips silently if
/// there's nothing to back up yet.
Future<void> writeAutoBackup(List<PunchEvent> events, double targetHours) async {
  if (events.isEmpty) return;
  final json = buildBackupJson(events, targetHours);

  // MediaStore.saveFile copies from a temp path into Download/Punchly and
  // deletes the temp file itself - it doesn't accept raw bytes directly.
  final tempDir = await getTemporaryDirectory();
  final tempFile = File('${tempDir.path}/$autoBackupFileName');
  await tempFile.writeAsString(json);
  final result = await MediaStore().saveFile(
    tempFilePath: tempFile.path,
    dirType: DirType.download,
    dirName: DirName.download,
  );
  if (result == null || !result.isSuccessful) {
    throw const FileSystemException('Could not update the automatic backup.');
  }
}

/// Read a temporary copy instead of opening or altering the public backup.
Future<BackupData?> readAutoBackup() async {
  await initAutoBackup();
  final media = MediaStore();
  if (!await media.isFileExist(
    fileName: autoBackupFileName,
    dirType: DirType.download,
    dirName: DirName.download,
  )) {
    return null;
  }
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/punchly-read-${DateTime.now().microsecondsSinceEpoch}.json');
  try {
    final ok = await media.readFile(
      fileName: autoBackupFileName,
      tempFilePath: file.path,
      dirType: DirType.download,
      dirName: DirName.download,
    );
    if (!ok) throw const FileSystemException('Could not read the automatic backup.');
    return parseBackupJson(await file.readAsString());
  } finally {
    if (await file.exists()) await file.delete();
  }
}

/// Deletes the auto-backup file if present. Returns true if a file was
/// actually removed.
Future<bool> deleteAutoBackup() async {
  return MediaStore().deleteFile(
    fileName: autoBackupFileName,
    dirType: DirType.download,
    dirName: DirName.download,
  );
}

class BackupData {
  final List<PunchEvent> events;
  final double? targetHours;
  BackupData({required this.events, this.targetHours});
}

/// Thrown when an imported file isn't a valid Punchly backup. The message
/// is written to be shown directly to the user.
class InvalidBackupException implements Exception {
  final String message;
  InvalidBackupException(this.message);
  @override
  String toString() => message;
}

const _knownTypeKeys = {'in', 'break_start', 'break_end', 'out'};

String buildBackupJson(List<PunchEvent> events, double targetHours) {
  final map = {
    'app': 'punchly',
    'version': 1,
    'exportedAt': DateTime.now().millisecondsSinceEpoch,
    'targetHours': targetHours,
    'events': events.map((e) => e.toMap()).toList(),
  };
  return const JsonEncoder.withIndent('  ').convert(map);
}

/// Parses and validates a backup file's contents. Throws
/// [InvalidBackupException] with a user-facing message on any malformed
/// data - the whole file is rejected rather than partially imported.
BackupData parseBackupJson(String raw) {
  final Object? decoded;
  try {
    decoded = jsonDecode(raw);
  } on FormatException {
    throw InvalidBackupException("This file isn't valid JSON.");
  }

  if (decoded is! Map) {
    throw InvalidBackupException('Unexpected backup format.');
  }

  final rawEvents = decoded['events'];
  if (rawEvents is! List) {
    throw InvalidBackupException("This doesn't look like a Punchly backup file.");
  }

  final events = <PunchEvent>[];
  final seenIds = <String>{};
  for (final item in rawEvents) {
    if (item is! Map) {
      throw InvalidBackupException('A stamp entry in this file is malformed.');
    }
    final id = item['id'];
    final type = item['type'];
    final t = item['t'];
    if (id is! String || id.isEmpty) {
      throw InvalidBackupException('A stamp is missing its id.');
    }
    if (!seenIds.add(id)) {
      throw InvalidBackupException('This file has duplicate stamp ids.');
    }
    if (type is! String || !_knownTypeKeys.contains(type)) {
      throw InvalidBackupException('A stamp has an unknown type.');
    }
    if (t is! num) {
      throw InvalidBackupException('A stamp has an invalid time.');
    }
    events.add(PunchEvent(id: id, type: PunchTypeX.fromKey(type), t: t.round()));
  }

  double? targetHours;
  final rawTarget = decoded['targetHours'];
  if (rawTarget is num && rawTarget > 0 && rawTarget <= 24) {
    targetHours = rawTarget.toDouble();
  }

  return BackupData(events: events, targetHours: targetHours);
}

import 'dart:developer' as developer;
import 'package:hive_flutter/hive_flutter.dart';
import '../../../core/constants/hive_constants.dart';
import '../../models/note_model.dart';

abstract class NotesLocalDataSource {
  List<NoteModel> getCachedNotes();
  Future<void> cacheNote(NoteModel note);
  Future<void> updateCacheTtl();
  bool isCacheStale();
  Box get notesBox;
}

class NotesLocalDataSourceImpl implements NotesLocalDataSource {
  final Box _notesBox;
  final Box _metaBox;

  NotesLocalDataSourceImpl({required Box notesBox, required Box metaBox})
    : _notesBox = notesBox,
      _metaBox = metaBox;

  @override
  List<NoteModel> getCachedNotes() {
    final notes =
        _notesBox.values
            .whereType<Map>()
            .map((e) => NoteModel.fromMap(e))
            .toList()
          ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return notes;
  }

  @override
  Future<void> cacheNote(NoteModel note) async {
    if (_notesBox.containsKey(note.id)) {
      final existing = NoteModel.fromMap(
        Map<dynamic, dynamic>.from(_notesBox.get(note.id) as Map),
      );
      // LWW: only cache if incoming is newer
      if (note.updatedAt.isBefore(existing.updatedAt)) {
        developer.log(
          'Local: Skipped stale write for note ${note.id}',
          name: 'NotesLocalDS',
        );
        return;
      }
    }
    await _notesBox.put(note.id, note.toMap());
    developer.log('Local: Cached note ${note.id}', name: 'NotesLocalDS');
  }

  @override
  Future<void> updateCacheTtl() async {
    await _metaBox.put(HiveConstants.ttlKey, DateTime.now().toIso8601String());
  }

  @override
  bool isCacheStale() {
    final raw = _metaBox.get(HiveConstants.ttlKey);
    if (raw == null) return true;
    final lastRefreshed = DateTime.parse(raw as String);
    return DateTime.now().difference(lastRefreshed).inSeconds >=
        HiveConstants.cacheTtlSeconds;
  }

  @override
  Box get notesBox => _notesBox;
}

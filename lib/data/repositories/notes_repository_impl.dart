import 'dart:developer' as developer;
import 'package:uuid/uuid.dart';
import '../../core/network/connectivity_service.dart';
import '../../core/utils/idempotency_helper.dart';
import '../../domain/entities/note.dart';
import '../../domain/entities/sync_action.dart';
import '../../domain/repositories/notes_repository.dart';
import '../datasources/local/notes_local_datasource.dart';
import '../datasources/local/queue_local_datasource.dart';
import '../datasources/remote/mock_firebase_datasource.dart';
import '../models/note_model.dart';
import '../models/sync_action_model.dart';

class NotesRepositoryImpl implements NotesRepository {
  final NotesLocalDataSource _localDs;
  final QueueLocalDataSource _queueDs;
  final RemoteDataSource _remoteDs;
  final ConnectivityService _connectivity;

  const NotesRepositoryImpl({
    required NotesLocalDataSource localDs,
    required QueueLocalDataSource queueDs,
    required RemoteDataSource remoteDs,
    required ConnectivityService connectivity,
  }) : _localDs = localDs,
       _queueDs = queueDs,
       _remoteDs = remoteDs,
       _connectivity = connectivity;

  @override
  List<Note> getCachedNotes() => _localDs.getCachedNotes();

  @override
  Future<void> refreshFromRemote() async {
    try {
      if (!await _connectivity.isConnected) {
        developer.log('Refresh skipped: device is offline', name: 'NotesRepo');
        return;
      }
      // Bonus: TTL guard — skip refresh if cache is still fresh
      if (!_localDs.isCacheStale()) {
        developer.log(
          'Refresh skipped: cache is fresh (TTL not expired)',
          name: 'NotesRepo',
        );
        return;
      }
      final remoteNotes = await _remoteDs.fetchNotes();
      for (final noteMap in remoteNotes) {
        await _localDs.cacheNote(NoteModel.fromMap(noteMap));
      }
      await _localDs.updateCacheTtl();
      developer.log(
        'Background refresh done — ${remoteNotes.length} notes pulled',
        name: 'NotesRepo',
      );
    } catch (e) {
      developer.log('Remote refresh error: $e', name: 'NotesRepo');
    }
  }

  @override
  Future<void> addNote(String content, {bool simulateFailure = false}) async {
    final note = NoteModel(
      id: const Uuid().v4(),
      content: content,
      likes: 0,
      updatedAt: DateTime.now(),
    );

    // Local-first: show immediately in UI by writing to cache
    await _localDs.cacheNote(note);

    // Queue the sync action with a fresh idempotency UUID
    final action = SyncActionModel(
      id: IdempotencyHelper.generateActionId(),
      type: SyncActionType.addNote,
      payload: {...note.toMap(), 'simulateFailure': simulateFailure},
      createdAt: DateTime.now(),
      simulateFailure: simulateFailure,
    );
    await _queueDs.enqueueAction(action);
    developer.log(
      'Queue: add_note enqueued (id=${action.id}). Pending: ${_queueDs.pendingCount}',
      name: 'NotesRepo',
    );
  }

  @override
  Future<void> likeNote(String noteId) async {
    // Local-first: increment like count immediately
    final notes = _localDs.getCachedNotes();
    final existing = notes.where((n) => n.id == noteId).firstOrNull;
    if (existing != null) {
      final updated = NoteModel(
        id: existing.id,
        content: existing.content,
        likes: existing.likes + 1,
        updatedAt: DateTime.now(),
      );
      await _localDs.cacheNote(updated);
    }

    // Queue the sync action
    final action = SyncActionModel(
      id: IdempotencyHelper.generateActionId(),
      type: SyncActionType.likeNote,
      payload: {'id': noteId},
      createdAt: DateTime.now(),
    );
    await _queueDs.enqueueAction(action);
    developer.log(
      'Queue: like_note enqueued (id=${action.id}). Pending: ${_queueDs.pendingCount}',
      name: 'NotesRepo',
    );
  }
}

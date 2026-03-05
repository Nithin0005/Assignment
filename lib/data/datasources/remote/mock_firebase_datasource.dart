import 'dart:developer' as developer;

/// Abstract contract for the remote data source (mock Firebase).
abstract class RemoteDataSource {
  Future<void> processAction(Map<String, dynamic> payload, String actionType);
  Future<List<Map<String, dynamic>>> fetchNotes();
}

/// Mock Firebase: in-memory store with idempotency key registry and
/// Last-Write-Wins (LWW) conflict resolution.
///
/// Conflict Strategy — Last-Write-Wins (LWW):
/// Rationale: Notes are user-authored text. The latest user intent should
/// always win. We attach an `updatedAt` ISO timestamp on every local write.
/// The backend only overwrites if the incoming timestamp is strictly newer,
/// ensuring no stale/retried write rolls back a more recent change.
class MockFirebaseDataSource implements RemoteDataSource {
  final Map<String, dynamic> _remoteNotes = {};

  // Idempotency registry: each UUID action ID is recorded after processing.
  // Retries with the same ID are rejected before any side-effects occur.
  final Set<String> _processedActionIds = {};

  MockFirebaseDataSource() {
    // Seed remote with one existing note
    _remoteNotes['note_seed'] = {
      'id': 'note_seed',
      'content': 'Welcome! This note came from the server 🌐',
      'likes': 2,
      'updatedAt': DateTime.now()
          .subtract(const Duration(days: 1))
          .toIso8601String(),
    };
  }

  @override
  Future<void> processAction(
    Map<String, dynamic> payload,
    String actionType,
  ) async {
    await Future.delayed(const Duration(seconds: 1));

    if (payload['simulateFailure'] == true) {
      throw Exception('Transient Network Failure (simulated)');
    }

    final String actionId = payload['actionId'] as String;

    // Idempotency guard
    if (_processedActionIds.contains(actionId)) {
      developer.log(
        'Backend: Duplicate action $actionId blocked — idempotency guard active',
        name: 'MockFirebase',
      );
      return;
    }

    if (actionType == 'add_note') {
      final String noteId = payload['id'] as String;
      final DateTime incomingTs = DateTime.parse(
        payload['updatedAt'] as String,
      );

      if (_remoteNotes.containsKey(noteId)) {
        final DateTime existingTs = DateTime.parse(
          _remoteNotes[noteId]['updatedAt'] as String,
        );
        // LWW: overwrite only if incoming is newer
        if (incomingTs.isAfter(existingTs)) {
          _remoteNotes[noteId] = _cleanPayload(payload);
          developer.log(
            'Backend: Note updated (LWW applied)',
            name: 'MockFirebase',
          );
        } else {
          developer.log(
            'Backend: Stale update rejected (LWW conflict resolution)',
            name: 'MockFirebase',
          );
        }
      } else {
        _remoteNotes[noteId] = _cleanPayload(payload);
        developer.log(
          'Backend: New note saved: "${payload['content']}"',
          name: 'MockFirebase',
        );
      }
    } else if (actionType == 'like_note') {
      final String noteId = payload['id'] as String;
      if (_remoteNotes.containsKey(noteId)) {
        _remoteNotes[noteId]['likes'] =
            (_remoteNotes[noteId]['likes'] as int? ?? 0) + 1;
        developer.log('Backend: Note liked (id=$noteId)', name: 'MockFirebase');
      }
    }

    _processedActionIds.add(actionId);
  }

  @override
  Future<List<Map<String, dynamic>>> fetchNotes() async {
    await Future.delayed(const Duration(milliseconds: 500));
    return _remoteNotes.values
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Map<String, dynamic> _cleanPayload(Map<String, dynamic> payload) {
    final result = Map<String, dynamic>.from(payload);
    result.remove('actionId');
    result.remove('simulateFailure');
    return result;
  }
}

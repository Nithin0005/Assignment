import '../entities/note.dart';

abstract class NotesRepository {
  List<Note> getCachedNotes();
  Future<void> refreshFromRemote();
  Future<void> addNote(String content, {bool simulateFailure});
  Future<void> likeNote(String noteId);
}

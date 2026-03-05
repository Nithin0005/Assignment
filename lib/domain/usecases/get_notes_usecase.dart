import '../entities/note.dart';
import '../repositories/notes_repository.dart';

class GetNotesUseCase {
  final NotesRepository _repository;
  GetNotesUseCase(this._repository);

  List<Note> call() => _repository.getCachedNotes();
}

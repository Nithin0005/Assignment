import '../repositories/notes_repository.dart';

class LikeNoteUseCase {
  final NotesRepository _repository;
  LikeNoteUseCase(this._repository);

  Future<void> call(String noteId) => _repository.likeNote(noteId);
}

import '../repositories/notes_repository.dart';

class AddNoteUseCase {
  final NotesRepository _repository;
  AddNoteUseCase(this._repository);

  Future<void> call(String content, {bool simulateFailure = false}) =>
      _repository.addNote(content, simulateFailure: simulateFailure);
}

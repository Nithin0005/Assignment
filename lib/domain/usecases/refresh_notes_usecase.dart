import '../repositories/notes_repository.dart';

class RefreshNotesUseCase {
  final NotesRepository _repository;
  RefreshNotesUseCase(this._repository);

  Future<void> call() => _repository.refreshFromRemote();
}

import '../../../domain/entities/note.dart';

abstract class NotesState {
  const NotesState();
}

class NotesInitial extends NotesState {
  const NotesInitial();
}

class NotesLoading extends NotesState {
  const NotesLoading();
}

class NotesLoaded extends NotesState {
  final List<Note> notes;
  final bool isRefreshing;

  const NotesLoaded(this.notes, {this.isRefreshing = false});

  NotesLoaded copyWith({List<Note>? notes, bool? isRefreshing}) => NotesLoaded(
    notes ?? this.notes,
    isRefreshing: isRefreshing ?? this.isRefreshing,
  );
}

class NotesError extends NotesState {
  final String message;
  const NotesError(this.message);
}

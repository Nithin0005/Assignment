abstract class NotesEvent {
  const NotesEvent();
}

class LoadNotesEvent extends NotesEvent {
  const LoadNotesEvent();
}

class RefreshNotesEvent extends NotesEvent {
  const RefreshNotesEvent();
}

class AddNoteEvent extends NotesEvent {
  final String content;
  final bool simulateFailure;

  const AddNoteEvent(this.content, {this.simulateFailure = false});
}

class LikeNoteEvent extends NotesEvent {
  final String noteId;
  const LikeNoteEvent(this.noteId);
}

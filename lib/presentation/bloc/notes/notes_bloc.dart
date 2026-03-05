import 'dart:developer' as developer;
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../domain/usecases/add_note_usecase.dart';
import '../../../domain/usecases/get_notes_usecase.dart';
import '../../../domain/usecases/like_note_usecase.dart';
import '../../../domain/usecases/refresh_notes_usecase.dart';
import 'notes_event.dart';
import 'notes_state.dart';

class NotesBloc extends Bloc<NotesEvent, NotesState> {
  final GetNotesUseCase _getNotesUseCase;
  final AddNoteUseCase _addNoteUseCase;
  final LikeNoteUseCase _likeNoteUseCase;
  final RefreshNotesUseCase _refreshNotesUseCase;

  NotesBloc({
    required GetNotesUseCase getNotesUseCase,
    required AddNoteUseCase addNoteUseCase,
    required LikeNoteUseCase likeNoteUseCase,
    required RefreshNotesUseCase refreshNotesUseCase,
  }) : _getNotesUseCase = getNotesUseCase,
       _addNoteUseCase = addNoteUseCase,
       _likeNoteUseCase = likeNoteUseCase,
       _refreshNotesUseCase = refreshNotesUseCase,
       super(const NotesInitial()) {
    on<LoadNotesEvent>(_onLoad);
    on<RefreshNotesEvent>(_onRefresh);
    on<AddNoteEvent>(_onAddNote);
    on<LikeNoteEvent>(_onLikeNote);
  }

  void _onLoad(LoadNotesEvent event, Emitter<NotesState> emit) {
    final notes = _getNotesUseCase();
    emit(NotesLoaded(notes));
    developer.log(
      'NotesBloc: ${notes.length} notes loaded from cache',
      name: 'NotesBloc',
    );
  }

  Future<void> _onRefresh(
    RefreshNotesEvent event,
    Emitter<NotesState> emit,
  ) async {
    if (state is NotesLoaded) {
      emit((state as NotesLoaded).copyWith(isRefreshing: true));
    }
    await _refreshNotesUseCase();
    emit(NotesLoaded(_getNotesUseCase()));
    developer.log('NotesBloc: Background refresh complete', name: 'NotesBloc');
  }

  Future<void> _onAddNote(AddNoteEvent event, Emitter<NotesState> emit) async {
    await _addNoteUseCase(
      event.content,
      simulateFailure: event.simulateFailure,
    );
    emit(NotesLoaded(_getNotesUseCase()));
    developer.log(
      'NotesBloc: Note added (simulateFailure=${event.simulateFailure})',
      name: 'NotesBloc',
    );
  }

  Future<void> _onLikeNote(
    LikeNoteEvent event,
    Emitter<NotesState> emit,
  ) async {
    await _likeNoteUseCase(event.noteId);
    emit(NotesLoaded(_getNotesUseCase()));
    developer.log('NotesBloc: Note ${event.noteId} liked', name: 'NotesBloc');
  }
}

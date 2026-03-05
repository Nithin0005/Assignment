import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/notes/notes_bloc.dart';
import '../bloc/notes/notes_event.dart';
import '../bloc/notes/notes_state.dart';
import '../bloc/sync/sync_bloc.dart';
import '../bloc/sync/sync_event.dart';
import '../widgets/add_note_dialog.dart';
import '../widgets/note_list_item.dart';
import '../widgets/observability_panel.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  void initState() {
    super.initState();
    // Load from cache instantly, then trigger background refresh
    context.read<NotesBloc>()
      ..add(const LoadNotesEvent())
      ..add(const RefreshNotesEvent());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        elevation: 0,
        title: const Text(
          '📝 Offline-First Notes',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          BlocBuilder<SyncBloc, dynamic>(
            builder: (context, _) => IconButton(
              icon: const Icon(Icons.sync_rounded, color: Color(0xFF38BDF8)),
              tooltip: 'Force Sync',
              onPressed: () {
                context.read<SyncBloc>().add(const TriggerSyncEvent());
                context.read<NotesBloc>().add(const RefreshNotesEvent());
              },
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          const ObservabilityPanel(),
          const SizedBox(height: 8),
          Expanded(
            child: BlocBuilder<NotesBloc, NotesState>(
              builder: (context, state) {
                if (state is NotesInitial || state is NotesLoading) {
                  return const Center(
                    child: CircularProgressIndicator(color: Color(0xFF38BDF8)),
                  );
                }
                if (state is NotesError) {
                  return Center(
                    child: Text(
                      state.message,
                      style: const TextStyle(color: Colors.redAccent),
                    ),
                  );
                }
                if (state is NotesLoaded) {
                  if (state.notes.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.note_add_outlined,
                            size: 72,
                            color: Colors.grey.shade700,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No notes yet.\nTap + to add one — works offline!',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.grey.shade500,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  return RefreshIndicator(
                    color: Colors.cyanAccent,
                    backgroundColor: const Color(0xFF1E293B),
                    onRefresh: () async {
                      context.read<NotesBloc>().add(const RefreshNotesEvent());
                      context.read<SyncBloc>().add(const TriggerSyncEvent());
                    },
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                      itemCount: state.notes.length,
                      itemBuilder: (context, index) =>
                          NoteListItem(note: state.notes[index]),
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          FloatingActionButton.extended(
            heroTag: 'fab_retry',
            backgroundColor: const Color(0xFFFF6B35),
            foregroundColor: Colors.white,
            icon: const Icon(Icons.warning_amber_rounded),
            label: const Text('Add & Test Retry'),
            onPressed: () async {
              // Capture refs before the async gap
              final notesBloc = context.read<NotesBloc>();
              final syncBloc = context.read<SyncBloc>();
              final messenger = ScaffoldMessenger.of(context);
              final content = await AddNoteDialog.show(
                context,
                isRetryTest: true,
              );
              if (content != null && mounted) {
                notesBloc.add(AddNoteEvent(content, simulateFailure: true));
                syncBloc.add(const TriggerSyncEvent());
                messenger.showSnackBar(
                  const SnackBar(
                    backgroundColor: Color(0xFFFF6B35),
                    content: Text(
                      '⚠️ Queued with failure flag — will fail then retry!',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                );
              }
            },
          ),
          const SizedBox(height: 12),
          FloatingActionButton.extended(
            heroTag: 'fab_add',
            backgroundColor: const Color(0xFF38BDF8),
            foregroundColor: Colors.black,
            icon: const Icon(Icons.add_rounded),
            label: const Text(
              'Add Note',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            onPressed: () async {
              // Capture refs before the async gap
              final notesBloc = context.read<NotesBloc>();
              final syncBloc = context.read<SyncBloc>();
              final messenger = ScaffoldMessenger.of(context);
              final content = await AddNoteDialog.show(context);
              if (content != null && mounted) {
                notesBloc.add(AddNoteEvent(content));
                syncBloc.add(const TriggerSyncEvent());
                messenger.showSnackBar(
                  const SnackBar(
                    backgroundColor: Color(0xFF238636),
                    content: Text(
                      '✅ Note saved locally & queued for sync!',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }
}

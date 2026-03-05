import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'core/constants/hive_constants.dart';
import 'core/network/connectivity_service.dart';
import 'data/datasources/local/notes_local_datasource.dart';
import 'data/datasources/local/queue_local_datasource.dart';
import 'data/datasources/remote/mock_firebase_datasource.dart';
import 'data/repositories/notes_repository_impl.dart';
import 'domain/usecases/add_note_usecase.dart';
import 'domain/usecases/get_notes_usecase.dart';
import 'domain/usecases/like_note_usecase.dart';
import 'domain/usecases/refresh_notes_usecase.dart';
import 'presentation/bloc/notes/notes_bloc.dart';
import 'presentation/bloc/notes/notes_event.dart';
import 'presentation/bloc/sync/sync_bloc.dart';
import 'presentation/bloc/sync/sync_event.dart';
import 'presentation/pages/home_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();

  // Open Hive boxes — queue persists across restarts as required
  final queueBox = await Hive.openBox(HiveConstants.actionQueueBox);
  final notesBox = await Hive.openBox(HiveConstants.notesCacheBox);
  final metaBox = await Hive.openBox(HiveConstants.cacheMetaBox);

  // ---------- Dependency Injection (composition root) ----------
  final connectivity = ConnectivityService(Connectivity());
  final remoteDs = MockFirebaseDataSource();
  final localDs = NotesLocalDataSourceImpl(
    notesBox: notesBox,
    metaBox: metaBox,
  );
  final queueDs = QueueLocalDataSourceImpl(queueBox: queueBox);

  final repository = NotesRepositoryImpl(
    localDs: localDs,
    queueDs: queueDs,
    remoteDs: remoteDs,
    connectivity: connectivity,
  );

  developer.log(
    'App started. Pending queue on boot: ${queueDs.pendingCount}',
    name: 'App',
  );

  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider<NotesBloc>(
          create: (_) => NotesBloc(
            getNotesUseCase: GetNotesUseCase(repository),
            addNoteUseCase: AddNoteUseCase(repository),
            likeNoteUseCase: LikeNoteUseCase(repository),
            refreshNotesUseCase: RefreshNotesUseCase(repository),
          )..add(const LoadNotesEvent()),
        ),
        BlocProvider<SyncBloc>(
          create: (ctx) {
            // Capture NotesBloc synchronously before any async gap
            final notesBloc = ctx.read<NotesBloc>();
            final syncBloc = SyncBloc(
              queueDs: queueDs,
              remoteDs: remoteDs,
              connectivity: connectivity,
            );
            // Auto-sync + refresh notes when connectivity is restored
            connectivity.onConnectivityChanged.listen((isConnected) {
              if (isConnected) {
                developer.log(
                  'App: Connectivity restored — auto-syncing',
                  name: 'App',
                );
                syncBloc.add(const ConnectivityRestoredEvent());
                notesBloc.add(const RefreshNotesEvent());
              }
            });
            // Drain leftover queue from previous app session on startup
            if (queueDs.pendingCount > 0) {
              developer.log(
                'App: Pending queue found on restart (${queueDs.pendingCount}) — triggering sync',
                name: 'App',
              );
              syncBloc.add(const TriggerSyncEvent());
            }
            return syncBloc;
          },
        ),
      ],
      child: const OfflineNotesApp(),
    ),
  );
}

class OfflineNotesApp extends StatelessWidget {
  const OfflineNotesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Offline-First Notes',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.dark(
          primary: const Color(0xFF38BDF8), // sky-400
          secondary: const Color(0xFFA78BFA), // violet-400
          surface: const Color(0xFF1E293B), // slate-800
          onSurface: Colors.white,
        ),
        scaffoldBackgroundColor: const Color(
          0xFF0F172A,
        ), // slate-900 (deep navy)
      ),
      home: const HomePage(),
    );
  }
}

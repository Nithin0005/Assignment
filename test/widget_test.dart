// Widget integration smoke-test — verifies app scaffolding renders correctly.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:assignment/core/constants/hive_constants.dart';
import 'package:assignment/core/network/connectivity_service.dart';
import 'package:assignment/data/datasources/local/notes_local_datasource.dart';
import 'package:assignment/data/datasources/local/queue_local_datasource.dart';
import 'package:assignment/data/datasources/remote/mock_firebase_datasource.dart';
import 'package:assignment/data/repositories/notes_repository_impl.dart';
import 'package:assignment/domain/usecases/add_note_usecase.dart';
import 'package:assignment/domain/usecases/get_notes_usecase.dart';
import 'package:assignment/domain/usecases/like_note_usecase.dart';
import 'package:assignment/domain/usecases/refresh_notes_usecase.dart';
import 'package:assignment/presentation/bloc/notes/notes_bloc.dart';
import 'package:assignment/presentation/bloc/notes/notes_event.dart';
import 'package:assignment/presentation/bloc/sync/sync_bloc.dart';
import 'package:assignment/main.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('OfflineNotesApp renders app bar and FABs', (tester) async {
    await Hive.initFlutter();
    final queueBox = await Hive.openBox(HiveConstants.actionQueueBox);
    final notesBox = await Hive.openBox(HiveConstants.notesCacheBox);
    final metaBox = await Hive.openBox(HiveConstants.cacheMetaBox);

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

    await tester.pumpWidget(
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
            create: (_) => SyncBloc(
              queueDs: queueDs,
              remoteDs: remoteDs,
              connectivity: connectivity,
            ),
          ),
        ],
        child: const OfflineNotesApp(),
      ),
    );

    await tester.pump();
    expect(find.text('Offline-First Notes'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsWidgets);
  });
}

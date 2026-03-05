import 'dart:developer' as developer;
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/network/connectivity_service.dart';
import '../../../data/datasources/local/queue_local_datasource.dart';
import '../../../data/datasources/remote/mock_firebase_datasource.dart';
import '../../../data/models/sync_action_model.dart';
import '../../../domain/entities/sync_action.dart';
import 'sync_event.dart';
import 'sync_state.dart';

class SyncBloc extends Bloc<SyncEvent, SyncState> {
  final QueueLocalDataSource _queueDs;
  final RemoteDataSource _remoteDs;
  final ConnectivityService _connectivity;
  bool _isSyncing = false;

  SyncBloc({
    required QueueLocalDataSource queueDs,
    required RemoteDataSource remoteDs,
    required ConnectivityService connectivity,
  }) : _queueDs = queueDs,
       _remoteDs = remoteDs,
       _connectivity = connectivity,
       super(SyncState(pendingCount: queueDs.pendingCount)) {
    on<TriggerSyncEvent>(_onTriggerSync);
    on<ConnectivityRestoredEvent>(_onConnectivityRestored);
  }

  Future<void> _onConnectivityRestored(
    ConnectivityRestoredEvent event,
    Emitter<SyncState> emit,
  ) async {
    developer.log(
      'SyncBloc: Connectivity restored — auto-triggering sync',
      name: 'SyncBloc',
    );
    add(const TriggerSyncEvent());
  }

  Future<void> _onTriggerSync(
    TriggerSyncEvent event,
    Emitter<SyncState> emit,
  ) async {
    if (_isSyncing) return;

    final connected = await _connectivity.isConnected;
    if (!connected) {
      developer.log('SyncBloc: Sync skipped — offline', name: 'SyncBloc');
      return;
    }

    final actions = _queueDs.getPendingActions();
    if (actions.isEmpty) {
      developer.log('SyncBloc: Queue empty, nothing to sync', name: 'SyncBloc');
      return;
    }

    _isSyncing = true;
    emit(state.copyWith(isSyncing: true, pendingCount: _queueDs.pendingCount));
    developer.log(
      'SyncBloc: Sync started for ${actions.length} queued actions',
      name: 'SyncBloc',
    );

    int successCount = state.successCount;
    int failedCount = state.failedCount;

    for (final action in actions) {
      try {
        final typeStr = action.type == SyncActionType.addNote
            ? 'add_note'
            : 'like_note';
        final payload = {
          ...action.payload,
          'actionId': action.id, // passed for idempotency check on backend
        };

        await _remoteDs.processAction(payload, typeStr);
        await _queueDs.removeAction(action.id);
        successCount++;
        developer.log(
          'SyncBloc: ✅ Synced action ${action.id}. Queue size: ${_queueDs.pendingCount}',
          name: 'SyncBloc',
        );
      } catch (e) {
        failedCount++;

        if (action.retryCount < 1) {
          // Retry once: clear simulateFailure so next attempt succeeds
          final retried = SyncActionModel(
            id: action.id,
            type: action.type,
            payload: Map<String, dynamic>.from(action.payload)
              ..['simulateFailure'] = false,
            createdAt: action.createdAt,
            retryCount: action.retryCount + 1,
            simulateFailure: false,
          );
          await _queueDs.updateAction(retried);
          developer.log(
            'SyncBloc: ⚠️ Action ${action.id} failed — scheduled for retry (attempt ${retried.retryCount}). Err: $e',
            name: 'SyncBloc',
          );
        } else {
          await _queueDs.removeAction(action.id);
          developer.log(
            'SyncBloc: ❌ Action ${action.id} permanently failed (max retries). Err: $e',
            name: 'SyncBloc',
          );
        }
        // Stop processing remaining actions until next sync trigger
        break;
      }
    }

    _isSyncing = false;
    final ts = DateTime.now().toLocal().toString().substring(0, 19);
    emit(
      state.copyWith(
        isSyncing: false,
        pendingCount: _queueDs.pendingCount,
        successCount: successCount,
        failedCount: failedCount,
        lastSyncMessage: 'Last sync: $ts',
      ),
    );
    developer.log(
      'SyncBloc: Sync complete. Pending=${_queueDs.pendingCount} Success=$successCount Failed=$failedCount',
      name: 'SyncBloc',
    );
  }
}

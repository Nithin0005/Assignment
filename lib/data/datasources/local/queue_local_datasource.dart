import 'package:hive_flutter/hive_flutter.dart';
import '../../models/sync_action_model.dart';

abstract class QueueLocalDataSource {
  List<SyncActionModel> getPendingActions();
  Future<void> enqueueAction(SyncActionModel action);
  Future<void> updateAction(SyncActionModel action);
  Future<void> removeAction(String actionId);
  int get pendingCount;
  Box get queueBox;
}

class QueueLocalDataSourceImpl implements QueueLocalDataSource {
  final Box _queueBox;

  QueueLocalDataSourceImpl({required Box queueBox}) : _queueBox = queueBox;

  @override
  List<SyncActionModel> getPendingActions() {
    return _queueBox.values
        .whereType<Map>()
        .map((e) => SyncActionModel.fromMap(e))
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  @override
  Future<void> enqueueAction(SyncActionModel action) =>
      _queueBox.put(action.id, action.toMap());

  @override
  Future<void> updateAction(SyncActionModel action) =>
      _queueBox.put(action.id, action.toMap());

  @override
  Future<void> removeAction(String actionId) => _queueBox.delete(actionId);

  @override
  int get pendingCount => _queueBox.length;

  @override
  Box get queueBox => _queueBox;
}

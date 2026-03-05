abstract class SyncEvent {
  const SyncEvent();
}

class TriggerSyncEvent extends SyncEvent {
  const TriggerSyncEvent();
}

class ConnectivityRestoredEvent extends SyncEvent {
  const ConnectivityRestoredEvent();
}

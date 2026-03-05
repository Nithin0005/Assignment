class SyncState {
  final int pendingCount;
  final int successCount;
  final int failedCount;
  final bool isSyncing;
  final String? lastSyncMessage;

  const SyncState({
    this.pendingCount = 0,
    this.successCount = 0,
    this.failedCount = 0,
    this.isSyncing = false,
    this.lastSyncMessage,
  });

  SyncState copyWith({
    int? pendingCount,
    int? successCount,
    int? failedCount,
    bool? isSyncing,
    String? lastSyncMessage,
  }) => SyncState(
    pendingCount: pendingCount ?? this.pendingCount,
    successCount: successCount ?? this.successCount,
    failedCount: failedCount ?? this.failedCount,
    isSyncing: isSyncing ?? this.isSyncing,
    lastSyncMessage: lastSyncMessage ?? this.lastSyncMessage,
  );
}

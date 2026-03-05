enum SyncActionType { addNote, likeNote }

class SyncAction {
  final String id;
  final SyncActionType type;
  final Map<String, dynamic> payload;
  final DateTime createdAt;
  final int retryCount;
  final bool simulateFailure;

  const SyncAction({
    required this.id,
    required this.type,
    required this.payload,
    required this.createdAt,
    this.retryCount = 0,
    this.simulateFailure = false,
  });

  SyncAction copyWith({
    int? retryCount,
    bool? simulateFailure,
    Map<String, dynamic>? payload,
  }) => SyncAction(
    id: id,
    type: type,
    payload: payload ?? this.payload,
    createdAt: createdAt,
    retryCount: retryCount ?? this.retryCount,
    simulateFailure: simulateFailure ?? this.simulateFailure,
  );
}

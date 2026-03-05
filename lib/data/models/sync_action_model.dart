import '../../domain/entities/sync_action.dart';

class SyncActionModel extends SyncAction {
  const SyncActionModel({
    required super.id,
    required super.type,
    required super.payload,
    required super.createdAt,
    super.retryCount,
    super.simulateFailure,
  });

  factory SyncActionModel.fromMap(Map<dynamic, dynamic> map) {
    final typeStr = map['type'] as String;
    final type = typeStr == 'add_note'
        ? SyncActionType.addNote
        : SyncActionType.likeNote;
    return SyncActionModel(
      id: map['id'] as String,
      type: type,
      payload: Map<String, dynamic>.from(map['payload'] as Map),
      createdAt: DateTime.parse(map['createdAt'] as String),
      retryCount: map['retryCount'] as int? ?? 0,
      simulateFailure: map['simulateFailure'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'type': type == SyncActionType.addNote ? 'add_note' : 'like_note',
    'payload': payload,
    'createdAt': createdAt.toIso8601String(),
    'retryCount': retryCount,
    'simulateFailure': simulateFailure,
  };
}

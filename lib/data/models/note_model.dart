import '../../domain/entities/note.dart';

class NoteModel extends Note {
  const NoteModel({
    required super.id,
    required super.content,
    required super.likes,
    required super.updatedAt,
  });

  factory NoteModel.fromMap(Map<dynamic, dynamic> map) => NoteModel(
    id: map['id'] as String,
    content: map['content'] as String,
    likes: map['likes'] as int? ?? 0,
    updatedAt: DateTime.parse(map['updatedAt'] as String),
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'content': content,
    'likes': likes,
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory NoteModel.fromEntity(Note note) => NoteModel(
    id: note.id,
    content: note.content,
    likes: note.likes,
    updatedAt: note.updatedAt,
  );
}

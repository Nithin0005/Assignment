class Note {
  final String id;
  final String content;
  final int likes;
  final DateTime updatedAt;

  const Note({
    required this.id,
    required this.content,
    required this.likes,
    required this.updatedAt,
  });

  Note copyWith({
    String? id,
    String? content,
    int? likes,
    DateTime? updatedAt,
  }) => Note(
    id: id ?? this.id,
    content: content ?? this.content,
    likes: likes ?? this.likes,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}

import 'package:uuid/uuid.dart';

const _uuid = Uuid();

class NoteModel {
  final String id;
  final String userId;
  final String title;
  final String content;
  final String color;
  final String? backgroundImagePath;
  final bool isDeleted;
  final DateTime? deletedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isSynced;

  NoteModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.content,
    this.color = '#FFFFFF',
    this.backgroundImagePath,
    this.isDeleted = false,
    this.deletedAt,
    required this.createdAt,
    required this.updatedAt,
    this.isSynced = false,
  });

  factory NoteModel.create({
    required String userId,
    required String title,
    required String content,
    String color = '#FFFFFF',
    String? backgroundImagePath,
  }) {
    final now = DateTime.now();
    return NoteModel(
      id: _uuid.v4(),
      userId: userId,
      title: title,
      content: content,
      color: color,
      backgroundImagePath: backgroundImagePath,
      createdAt: now,
      updatedAt: now,
      isSynced: false,
    );
  }

  NoteModel copyWith({
    String? title,
    String? content,
    String? color,
    String? backgroundImagePath,
    bool? isDeleted,
    DateTime? deletedAt,
    DateTime? updatedAt,
    bool? isSynced,
    bool clearBackgroundImage = false,
  }) {
    return NoteModel(
      id: id,
      userId: userId,
      title: title ?? this.title,
      content: content ?? this.content,
      color: color ?? this.color,
      backgroundImagePath: clearBackgroundImage
          ? null
          : backgroundImagePath ?? this.backgroundImagePath,
      isDeleted: isDeleted ?? this.isDeleted,
      deletedAt: deletedAt ?? this.deletedAt,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
      isSynced: isSynced ?? false,
    );
  }

  Map<String, dynamic> toLocalMap() => {
        'id': id,
        'user_id': userId,
        'title': title,
        'content': content,
        'color': color,
        'background_image_path': backgroundImagePath,
        'is_deleted': isDeleted ? 1 : 0,
        'deleted_at': deletedAt?.toIso8601String(),
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
        'is_synced': isSynced ? 1 : 0,
      };

  factory NoteModel.fromLocalMap(Map<String, dynamic> map) {
    return NoteModel(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      title: map['title'] as String,
      content: map['content'] as String,
      color: map['color'] as String? ?? '#FFFFFF',
      backgroundImagePath: map['background_image_path'] as String?,
      isDeleted: (map['is_deleted'] as int? ?? 0) == 1,
      deletedAt: map['deleted_at'] != null
          ? DateTime.tryParse(map['deleted_at'] as String)
          : null,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
      isSynced: (map['is_synced'] as int? ?? 0) == 1,
    );
  }

  Map<String, dynamic> toSupabaseMap() => {
        'id': id,
        'user_id': userId,
        'title': title,
        'content': content,
        'color': color,
        'is_deleted': isDeleted,
        'deleted_at': deletedAt?.toIso8601String(),
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory NoteModel.fromSupabaseMap(Map<String, dynamic> map) {
    return NoteModel(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      title: map['title'] as String? ?? '',
      content: map['content'] as String? ?? '',
      color: map['color'] as String? ?? '#FFFFFF',
      isDeleted: map['is_deleted'] as bool? ?? false,
      deletedAt: map['deleted_at'] != null
          ? DateTime.tryParse(map['deleted_at'] as String)
          : null,
      createdAt:
          DateTime.tryParse(map['created_at'] as String? ?? '') ?? DateTime.now(),
      updatedAt:
          DateTime.tryParse(map['updated_at'] as String? ?? '') ?? DateTime.now(),
      isSynced: true,
    );
  }

  String get preview {
    if (content.isEmpty) return 'No additional text';
    return content.length > 120 ? '${content.substring(0, 120)}...' : content;
  }

  bool get isPermanentlyDeletable {
    if (!isDeleted || deletedAt == null) return false;
    return DateTime.now().difference(deletedAt!).inDays >= 30;
  }
}

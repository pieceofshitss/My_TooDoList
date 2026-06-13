import 'package:cloud_firestore/cloud_firestore.dart';

// ─── Enum Priority ────────────────────────────────────────────────────────
enum Priority { low, medium, high }

extension PriorityExt on Priority {
  String get label {
    switch (this) {
      case Priority.low: return 'Rendah';
      case Priority.medium: return 'Sedang';
      case Priority.high: return 'Tinggi';
    }
  }

  int get colorValue {
    switch (this) {
      case Priority.low: return 0xFF4CAF50;    // Hijau
      case Priority.medium: return 0xFFFF9800; // Orange
      case Priority.high: return 0xFFF44336;   // Merah
    }
  }
}

// ─── Enum Category ────────────────────────────────────────────────────────
enum TaskCategory { personal, work, shopping, health, education, other }

extension TaskCategoryExt on TaskCategory {
  String get label {
    switch (this) {
      case TaskCategory.personal: return 'Personal';
      case TaskCategory.work: return 'Pekerjaan';
      case TaskCategory.shopping: return 'Belanja';
      case TaskCategory.health: return 'Kesehatan';
      case TaskCategory.education: return 'Pendidikan';
      case TaskCategory.other: return 'Lainnya';
    }
  }

  String get icon {
    switch (this) {
      case TaskCategory.personal: return '👤';
      case TaskCategory.work: return '💼';
      case TaskCategory.shopping: return '🛒';
      case TaskCategory.health: return '❤️';
      case TaskCategory.education: return '📚';
      case TaskCategory.other: return '📌';
    }
  }
}

// ─── Task Model ───────────────────────────────────────────────────────────
class TaskModel {
  final String id;
  final String userId;
  final String title;
  final String description;
  final bool isCompleted;
  final Priority priority;
  final TaskCategory category;
  final DateTime? dueDate;
  final DateTime? reminderTime;
  final List<SubTask> subTasks;
  final List<String> tags;
  final DateTime createdAt;
  final DateTime updatedAt;

  TaskModel({
    required this.id,
    required this.userId,
    required this.title,
    this.description = '',
    this.isCompleted = false,
    this.priority = Priority.medium,
    this.category = TaskCategory.personal,
    this.dueDate,
    this.reminderTime,
    this.subTasks = const [],
    this.tags = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isOverdue =>
      dueDate != null && !isCompleted && dueDate!.isBefore(DateTime.now());

  double get subTaskProgress {
    if (subTasks.isEmpty) return 0;
    final done = subTasks.where((s) => s.isDone).length;
    return done / subTasks.length;
  }

  int get completedSubTasks => subTasks.where((s) => s.isDone).length;

  // ─── fromMap ────────────────────────────────────────────────────────────
  factory TaskModel.fromMap(Map<String, dynamic> map, String id) {
    return TaskModel(
      id: id,
      userId: map['user_id'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      isCompleted: map['is_completed'] ?? false,
      priority: Priority.values.firstWhere(
        (p) => p.name == map['priority'],
        orElse: () => Priority.medium,
      ),
      category: TaskCategory.values.firstWhere(
        (c) => c.name == map['category'],
        orElse: () => TaskCategory.personal,
      ),
      dueDate: map['due_date'] != null
          ? (map['due_date'] as Timestamp).toDate()
          : null,
      reminderTime: map['reminder_time'] != null
          ? (map['reminder_time'] as Timestamp).toDate()
          : null,
      subTasks: (map['sub_tasks'] as List<dynamic>?)
              ?.map((e) => SubTask.fromMap(e))
              .toList() ??
          [],
      tags: List<String>.from(map['tags'] ?? []),
      createdAt: (map['created_at'] as Timestamp).toDate(),
      updatedAt: (map['updated_at'] as Timestamp).toDate(),
    );
  }

  // ─── toMap ───────────────────────────────────────────────────────────────
  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'title': title,
      'description': description,
      'is_completed': isCompleted,
      'priority': priority.name,
      'category': category.name,
      'due_date': dueDate != null ? Timestamp.fromDate(dueDate!) : null,
      'reminder_time':
          reminderTime != null ? Timestamp.fromDate(reminderTime!) : null,
      'sub_tasks': subTasks.map((s) => s.toMap()).toList(),
      'tags': tags,
      'created_at': Timestamp.fromDate(createdAt),
      'updated_at': Timestamp.fromDate(updatedAt),
    };
  }

  // ─── copyWith ─────────────────────────────────────────────────────────────
  TaskModel copyWith({
    String? title,
    String? description,
    bool? isCompleted,
    Priority? priority,
    TaskCategory? category,
    DateTime? dueDate,
    DateTime? reminderTime,
    List<SubTask>? subTasks,
    List<String>? tags,
  }) {
    return TaskModel(
      id: id,
      userId: userId,
      title: title ?? this.title,
      description: description ?? this.description,
      isCompleted: isCompleted ?? this.isCompleted,
      priority: priority ?? this.priority,
      category: category ?? this.category,
      dueDate: dueDate ?? this.dueDate,
      reminderTime: reminderTime ?? this.reminderTime,
      subTasks: subTasks ?? this.subTasks,
      tags: tags ?? this.tags,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}

// ─── SubTask Model ────────────────────────────────────────────────────────
class SubTask {
  final String id;
  final String title;
  bool isDone;

  SubTask({
    required this.id,
    required this.title,
    this.isDone = false,
  });

  factory SubTask.fromMap(Map<String, dynamic> map) {
    return SubTask(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      isDone: map['is_done'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'is_done': isDone,
    };
  }
}

// ─── User Model ───────────────────────────────────────────────────────────
class UserModel {
  final String uid;
  final String name;
  final String email;
  final String? photoUrl;
  final int totalTasks;
  final int completedTasks;
  final DateTime createdAt;

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    this.photoUrl,
    this.totalTasks = 0,
    this.completedTasks = 0,
    required this.createdAt,
  });

  double get completionRate =>
      totalTasks == 0 ? 0 : completedTasks / totalTasks;

  factory UserModel.fromMap(Map<String, dynamic> map, String uid) {
    return UserModel(
      uid: uid,
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      photoUrl: map['photo_url'],
      totalTasks: map['total_tasks'] ?? 0,
      completedTasks: map['completed_tasks'] ?? 0,
      createdAt: (map['created_at'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'photo_url': photoUrl,
      'total_tasks': totalTasks,
      'completed_tasks': completedTasks,
      'created_at': Timestamp.fromDate(createdAt),
    };
  }
}
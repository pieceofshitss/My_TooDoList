import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/task_model.dart';

class TaskService {
  final _db = FirebaseFirestore.instance;

  CollectionReference _tasks(String uid) =>
      _db.collection('users').doc(uid).collection('tasks');

  void _updateCounter(String uid, Map<String, dynamic> data) {
    _db.collection('users').doc(uid).set(
      data,
      SetOptions(merge: true),
    ).catchError((_) {});
  }

  // ── Stream semua task ────────────────────────────────────────────────────
  Stream<List<TaskModel>> streamTasks(String uid, {
    bool? isCompleted,
    Priority? priority,
    TaskCategory? category,
    String? searchQuery,
  }) {
    Query q = _tasks(uid).orderBy('created_at', descending: true);
    if (isCompleted != null) q = q.where('is_completed', isEqualTo: isCompleted);
    if (priority != null) q = q.where('priority', isEqualTo: priority.name);
    if (category != null) q = q.where('category', isEqualTo: category.name);

    return q.snapshots().map((snap) {
      var list = snap.docs
          .map((d) => TaskModel.fromMap(d.data() as Map<String, dynamic>, d.id))
          .toList();
      if (searchQuery != null && searchQuery.isNotEmpty) {
        list = list.where((t) =>
            t.title.toLowerCase().contains(searchQuery.toLowerCase()) ||
            t.description.toLowerCase().contains(searchQuery.toLowerCase())).toList();
      }
      return list;
    });
  }

  // ── Task hari ini ────────────────────────────────────────────────────────
  Stream<List<TaskModel>> streamTodayTasks(String uid) {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = start.add(const Duration(days: 1));
    return _tasks(uid)
        .where('due_date', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('due_date', isLessThan: Timestamp.fromDate(end))
        .orderBy('due_date')
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => TaskModel.fromMap(d.data() as Map<String, dynamic>, d.id))
            .toList());
  }

  // ── Tambah task ──────────────────────────────────────────────────────────
  Future<String> addTask(String uid, TaskModel task) async {
    final taskRef = _tasks(uid).doc();
    await taskRef.set(task.toMap())
        .timeout(const Duration(seconds: 5), onTimeout: () {});
    _updateCounter(uid, {'total_tasks': FieldValue.increment(1)});
    return taskRef.id;
  }

  // ── Update task ──────────────────────────────────────────────────────────
  Future<void> updateTask(String uid, TaskModel task) async {
    await _tasks(uid).doc(task.id).update(task.toMap())
        .timeout(const Duration(seconds: 5), onTimeout: () {});
  }

  // ── Toggle selesai ───────────────────────────────────────────────────────
  Future<void> toggleComplete(String uid, TaskModel task) async {
    final newStatus = !task.isCompleted;
    await _tasks(uid).doc(task.id).update({
      'is_completed': newStatus,
      'updated_at': Timestamp.fromDate(DateTime.now()),
    }).timeout(const Duration(seconds: 5), onTimeout: () {});
    _updateCounter(uid, {'completed_tasks': FieldValue.increment(newStatus ? 1 : -1)});
  }

  // ── Hapus task ───────────────────────────────────────────────────────────
  Future<void> deleteTask(String uid, String taskId, bool wasCompleted) async {
    await _tasks(uid).doc(taskId).delete()
        .timeout(const Duration(seconds: 5), onTimeout: () {});
    _updateCounter(uid, {
      'total_tasks': FieldValue.increment(-1),
      if (wasCompleted) 'completed_tasks': FieldValue.increment(-1),
    });
  }

  // ── Update sub-task ──────────────────────────────────────────────────────
  Future<void> updateSubTask(String uid, String taskId, List<SubTask> subTasks) async {
    await _tasks(uid).doc(taskId).update({
      'sub_tasks': subTasks.map((s) => s.toMap()).toList(),
      'updated_at': Timestamp.fromDate(DateTime.now()),
    }).timeout(const Duration(seconds: 5), onTimeout: () {});
  }

  // ── Statistik ────────────────────────────────────────────────────────────
  Future<Map<String, int>> getStats(String uid) async {
    final all = await _tasks(uid).get();
    final tasks = all.docs
        .map((d) => TaskModel.fromMap(d.data() as Map<String, dynamic>, d.id))
        .toList();
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = todayStart.add(const Duration(days: 1));
    return {
      'total': tasks.length,
      'completed': tasks.where((t) => t.isCompleted).length,
      'pending': tasks.where((t) => !t.isCompleted).length,
      'overdue': tasks.where((t) => !t.isCompleted && t.dueDate != null && t.dueDate!.isBefore(now)).length,
      'today': tasks.where((t) => t.dueDate != null && t.dueDate!.isAfter(todayStart) && t.dueDate!.isBefore(todayEnd)).length,
      'high': tasks.where((t) => !t.isCompleted && t.priority == Priority.high).length,
    };
  }
}

import 'package:flutter/material.dart';
import '../../models/task_model.dart';
import '../../services/task_service.dart';
import 'package:firebase_auth/firebase_auth.dart';

class TaskDetailScreen extends StatefulWidget {
  const TaskDetailScreen({super.key});
  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  final _taskService = TaskService();
  String get uid => FirebaseAuth.instance.currentUser?.uid ?? '';

  @override
  Widget build(BuildContext context) {
    final task = ModalRoute.of(context)?.settings.arguments as TaskModel?;
    if (task == null) {
      return const Scaffold(body: Center(child: Text('Tugas tidak ditemukan')));
    }

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text('Detail Tugas', style: TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit, color: Color(0xFFFFC107)),
            onPressed: () => Navigator.pushNamed(context, '/edit-task', arguments: task),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Color(0xFFCF6679)),
            onPressed: () => _confirmDelete(context, task),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Header card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF1E1E1E),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF2A2A2A)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                _badge(
                  task.isCompleted ? '✓ Selesai' : '○ Belum Selesai',
                  task.isCompleted ? const Color(0xFF03DAC6) : const Color(0xFFFF9800),
                ),
                const SizedBox(width: 8),
                _badge(task.priority.label, Color(task.priority.colorValue)),
              ]),
              const SizedBox(height: 14),
              Text(task.title,
                  style: TextStyle(
                      fontSize: 22, fontWeight: FontWeight.bold,
                      decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                      color: task.isCompleted ? Colors.grey : Colors.white)),
              if (task.description.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(task.description,
                    style: const TextStyle(color: Colors.grey, fontSize: 15, height: 1.5)),
              ],
            ]),
          ),
          const SizedBox(height: 16),

          // Info rows
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1E1E1E),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF2A2A2A)),
            ),
            child: Column(children: [
              _InfoRow(Icons.category_outlined, 'Kategori', '${task.category.icon} ${task.category.label}'),
              if (task.dueDate != null)
                _InfoRow(Icons.calendar_today_outlined, 'Tenggat', _formatDt(task.dueDate!),
                    color: task.isOverdue ? const Color(0xFFCF6679) : null),
              _InfoRow(Icons.access_time, 'Dibuat', _formatDt(task.createdAt)),
            ]),
          ),
          const SizedBox(height: 16),

          // Sub tasks
          if (task.subTasks.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1E1E1E),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF2A2A2A)),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  const Text('Sub Tugas',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
                  Text('${task.completedSubTasks}/${task.subTasks.length} selesai',
                      style: const TextStyle(color: Colors.grey, fontSize: 13)),
                ]),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: task.subTaskProgress,
                    backgroundColor: const Color(0xFF2A2A2A),
                    valueColor: const AlwaysStoppedAnimation(Color(0xFFFFC107)),
                    minHeight: 6,
                  ),
                ),
                const SizedBox(height: 12),
                ...task.subTasks.map((s) => StatefulBuilder(
                      builder: (context, setS) => CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        value: s.isDone,
                        activeColor: const Color(0xFFFFC107),
                        checkColor: Colors.black,
                        title: Text(s.title,
                            style: TextStyle(
                                decoration: s.isDone ? TextDecoration.lineThrough : null,
                                color: s.isDone ? Colors.grey : Colors.white)),
                        onChanged: (v) {
                          setS(() => s.isDone = v ?? false);
                          _taskService.updateSubTask(uid, task.id, task.subTasks);
                        },
                      ),
                    )),
              ]),
            ),
            const SizedBox(height: 16),
          ],

          // Tombol aksi
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                // langsung pop, toggle di background
                Navigator.pop(context);
                _taskService.toggleComplete(uid, task).catchError((_) {});
              },
              icon: Icon(task.isCompleted ? Icons.undo : Icons.check_circle_outline),
              label: Text(task.isCompleted ? 'Tandai Belum Selesai' : 'Tandai Selesai ✓',
                  style: const TextStyle(fontSize: 16)),
              style: ElevatedButton.styleFrom(
                backgroundColor: task.isCompleted ? const Color(0xFFFF9800) : const Color(0xFFFFC107),
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _badge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color),
      ),
      child: Text(text, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }

  void _confirmDelete(BuildContext context, TaskModel task) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text('Hapus Tugas', style: TextStyle(color: Colors.white)),
        content: Text('Yakin ingin menghapus "${task.title}"?',
            style: const TextStyle(color: Colors.grey)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx); // tutup dialog
              Navigator.pop(context); // langsung balik ke home
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text('Tugas berhasil dihapus 🗑️'),
                backgroundColor: Color(0xFFCF6679),
              ));
              _taskService.deleteTask(uid, task.id, task.isCompleted).catchError((_) {});
            },
            child: const Text('Hapus', style: TextStyle(color: Color(0xFFCF6679))),
          ),
        ],
      ),
    );
  }

  String _formatDt(DateTime d) {
    final months = ['Jan','Feb','Mar','Apr','Mei','Jun','Jul','Agu','Sep','Okt','Nov','Des'];
    return '${d.day} ${months[d.month - 1]} ${d.year} '
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? color;
  const _InfoRow(this.icon, this.label, this.value, {this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(children: [
        Icon(icon, size: 18, color: color ?? const Color(0xFFFFC107)),
        const SizedBox(width: 12),
        Text('$label  ', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Colors.white)),
        Expanded(child: Text(value,
            style: TextStyle(color: color ?? Colors.grey, fontSize: 14))),
      ]),
    );
  }
}

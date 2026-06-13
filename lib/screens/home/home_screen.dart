import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import '../../models/task_model.dart';
import '../../services/task_service.dart';
import '../../services/auth_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  final _taskService = TaskService();
  final _auth = AuthService();
  late TabController _tabCtrl;
  String _search = '';
  Priority? _filterPriority;

  String get uid => FirebaseAuth.instance.currentUser?.uid ?? '';
  String get userName => FirebaseAuth.instance.currentUser?.displayName ?? 'Pengguna';

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Widget _buildProfileAvatar() {
    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, '/profile'),
      child: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('users').doc(uid).snapshots(),
        builder: (context, snap) {
          final data = snap.data?.data() as Map<String, dynamic>?;
          final photoUrl = data?['photoUrl'] as String?;
          if (photoUrl != null && photoUrl.startsWith('data:image')) {
            final bytes = base64Decode(photoUrl.split(',').last);
            return CircleAvatar(radius: 18, backgroundImage: MemoryImage(bytes));
          }
          if (photoUrl != null && photoUrl.startsWith('http')) {
            return CircleAvatar(radius: 18, backgroundImage: NetworkImage(photoUrl));
          }
          return const CircleAvatar(
            radius: 18,
            backgroundColor: Color(0xFF2A2A2A),
            child: Icon(Icons.person_outline, color: Colors.white, size: 20),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      body: SafeArea(
        child: Column(children: [
          Container(
            decoration: const BoxDecoration(
              color: Color(0xFF1E1E1E),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Halo, ${userName.split(' ').first} 👋',
                      style: const TextStyle(color: Colors.grey, fontSize: 14)),
                  const SizedBox(height: 2),
                  const Text('Tugas Kamu',
                      style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                ])),
                _buildProfileAvatar(),
              ]),
              const SizedBox(height: 14),
              StreamBuilder<List<TaskModel>>(
                stream: _taskService.streamTasks(uid),
                builder: (context, snap) {
                  final tasks = snap.data ?? [];
                  final done = tasks.where((t) => t.isCompleted).length;
                  final total = tasks.length;
                  final progress = total == 0 ? 0.0 : done / total;
                  return Column(children: [
                    Row(children: [
                      _statCard('Total', total.toString(), Icons.list_alt_rounded, const Color(0xFFFFC107)),
                      const SizedBox(width: 10),
                      _statCard('Selesai', done.toString(), Icons.check_circle_rounded, const Color(0xFF03DAC6)),
                      const SizedBox(width: 10),
                      _statCard('Belum', (total - done).toString(), Icons.radio_button_unchecked, const Color(0xFFFF9800)),
                    ]),
                    const SizedBox(height: 12),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      const Text('Progress Hari Ini', style: TextStyle(color: Colors.grey, fontSize: 12)),
                      Text('${(progress * 100).toInt()}%',
                          style: const TextStyle(color: Color(0xFFFFC107), fontSize: 12, fontWeight: FontWeight.bold)),
                    ]),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: progress,
                        backgroundColor: const Color(0xFF2A2A2A),
                        valueColor: const AlwaysStoppedAnimation(Color(0xFFFFC107)),
                        minHeight: 8,
                      ),
                    ),
                  ]);
                },
              ),
              const SizedBox(height: 14),
              TextField(
                onChanged: (v) => setState(() => _search = v),
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Cari tugas...',
                  hintStyle: const TextStyle(color: Colors.grey),
                  prefixIcon: const Icon(Icons.search, color: Colors.grey),
                  filled: true,
                  fillColor: const Color(0xFF2A2A2A),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                _filterChip('Semua', _filterPriority == null,
                    () => setState(() => _filterPriority = null)),
                ...Priority.values.map((p) => _filterChip(
                      p.label, _filterPriority == p,
                      () => setState(() => _filterPriority = _filterPriority == p ? null : p),
                      color: Color(p.colorValue),
                    )),
              ]),
            ),
          ),
          TabBar(
            controller: _tabCtrl,
            labelColor: const Color(0xFFFFC107),
            unselectedLabelColor: Colors.grey,
            indicatorColor: const Color(0xFFFFC107),
            tabs: const [Tab(text: 'Semua'), Tab(text: 'Belum'), Tab(text: 'Selesai')],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabCtrl,
              children: [
                _buildTaskList(null),
                _buildTaskList(false),
                _buildTaskList(true),
              ],
            ),
          ),
        ]),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pushNamed(context, '/add-task'),
        backgroundColor: const Color(0xFFFFC107),
        icon: const Icon(Icons.add, color: Colors.black),
        label: const Text('Tambah Tugas', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w600)),
      ),
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.bold)),
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 11)),
        ]),
      ),
    );
  }

  Widget _filterChip(String label, bool selected, VoidCallback onTap, {Color? color}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? (color ?? const Color(0xFFFFC107)).withOpacity(0.2) : const Color(0xFF1E1E1E),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? (color ?? const Color(0xFFFFC107)) : const Color(0xFF333333),
          ),
        ),
        child: Text(label,
            style: TextStyle(
                color: selected ? (color ?? const Color(0xFFFFC107)) : Colors.grey,
                fontSize: 13,
                fontWeight: selected ? FontWeight.w600 : FontWeight.normal)),
      ),
    );
  }

  Widget _buildTaskList(bool? isCompleted) {
    return StreamBuilder<List<TaskModel>>(
      stream: _taskService.streamTasks(uid, isCompleted: isCompleted, priority: _filterPriority, searchQuery: _search),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Color(0xFFFFC107)));
        }
        final tasks = snap.data ?? [];
        if (tasks.isEmpty) {
          return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.check_box_outline_blank, size: 72, color: Colors.grey.shade700),
            const SizedBox(height: 12),
            Text('Belum ada tugas', style: TextStyle(color: Colors.grey.shade600, fontSize: 16)),
          ]));
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
          itemCount: tasks.length,
          itemBuilder: (context, i) => _TaskTile(
            task: tasks[i],
            onToggle: () => _taskService.toggleComplete(uid, tasks[i]),
            onDelete: () => _taskService.deleteTask(uid, tasks[i].id, tasks[i].isCompleted),
            onTap: () => Navigator.pushNamed(context, '/task-detail', arguments: tasks[i]),
            onEdit: () => Navigator.pushNamed(context, '/edit-task', arguments: tasks[i]),
          ),
        );
      },
    );
  }
}

class _TaskTile extends StatelessWidget {
  final TaskModel task;
  final VoidCallback onToggle, onDelete, onTap, onEdit;
  const _TaskTile({required this.task, required this.onToggle, required this.onDelete, required this.onTap, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Slidable(
        endActionPane: ActionPane(motion: const DrawerMotion(), children: [
          SlidableAction(
            onPressed: (_) => onEdit(),
            backgroundColor: const Color(0xFF1565C0),
            foregroundColor: Colors.white,
            icon: Icons.edit,
            label: 'Edit',
            borderRadius: const BorderRadius.horizontal(left: Radius.circular(14)),
          ),
          SlidableAction(
            onPressed: (_) => onDelete(),
            backgroundColor: const Color(0xFFB71C1C),
            foregroundColor: Colors.white,
            icon: Icons.delete,
            label: 'Hapus',
            borderRadius: const BorderRadius.horizontal(right: Radius.circular(14)),
          ),
        ]),
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF1E1E1E),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: task.isOverdue ? const Color(0xFFCF6679).withOpacity(0.5) : const Color(0xFF2A2A2A),
              ),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              leading: GestureDetector(
                onTap: onToggle,
                child: Container(
                  width: 26, height: 26,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: task.isCompleted ? const Color(0xFFFFC107) : Colors.grey.shade600,
                      width: 2,
                    ),
                    color: task.isCompleted ? const Color(0xFFFFC107) : Colors.transparent,
                  ),
                  child: task.isCompleted ? const Icon(Icons.check, color: Colors.black, size: 16) : null,
                ),
              ),
              title: Text(task.title,
                  style: TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w600,
                      decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                      color: task.isCompleted ? Colors.grey : Colors.white),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (task.description.isNotEmpty)
                  Text(task.description,
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.grey, fontSize: 13)),
                const SizedBox(height: 4),
                Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Color(task.priority.colorValue).withOpacity(0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(task.priority.label,
                        style: TextStyle(color: Color(task.priority.colorValue), fontSize: 11, fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(width: 6),
                  Text('${task.category.icon} ${task.category.label}',
                      style: const TextStyle(color: Colors.grey, fontSize: 11)),
                  const Spacer(),
                  if (task.dueDate != null)
                    Row(children: [
                      Icon(Icons.schedule, size: 12,
                          color: task.isOverdue ? const Color(0xFFCF6679) : Colors.grey),
                      const SizedBox(width: 2),
                      Text(_formatDate(task.dueDate!),
                          style: TextStyle(fontSize: 11,
                              color: task.isOverdue ? const Color(0xFFCF6679) : Colors.grey)),
                    ]),
                ]),
                if (task.subTasks.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Row(children: [
                      Expanded(child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: task.subTaskProgress,
                          backgroundColor: const Color(0xFF2A2A2A),
                          valueColor: const AlwaysStoppedAnimation(Color(0xFFFFC107)),
                          minHeight: 4,
                        ),
                      )),
                      const SizedBox(width: 6),
                      Text('${task.completedSubTasks}/${task.subTasks.length}',
                          style: const TextStyle(fontSize: 11, color: Colors.grey)),
                    ]),
                  ),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime d) {
    final months = ['Jan','Feb','Mar','Apr','Mei','Jun','Jul','Agu','Sep','Okt','Nov','Des'];
    return '${d.day} ${months[d.month - 1]}';
  }
}

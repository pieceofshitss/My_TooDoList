import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';
import '../../models/task_model.dart';
import '../../services/task_service.dart';

class AddTaskScreen extends StatefulWidget {
  const AddTaskScreen({super.key});
  @override
  State<AddTaskScreen> createState() => _AddTaskScreenState();
}

class _AddTaskScreenState extends State<AddTaskScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _subTaskCtrl = TextEditingController();
  final _taskService = TaskService();
  final _uuid = const Uuid();

  Priority _priority = Priority.medium;
  TaskCategory _category = TaskCategory.personal;
  DateTime? _dueDate;
  DateTime? _reminderTime;
  final List<SubTask> _subTasks = [];
  bool _loading = false;

  String get uid => FirebaseAuth.instance.currentUser?.uid ?? '';

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    final task = TaskModel(
      id: '',
      userId: uid,
      title: _titleCtrl.text.trim(),
      description: _descCtrl.text.trim(),
      priority: _priority,
      category: _category,
      dueDate: _dueDate,
      reminderTime: _reminderTime,
      subTasks: _subTasks,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    // Langsung pop, simpan di background
    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Tugas berhasil ditambahkan ✓'),
              backgroundColor: Colors.green));
    }

    // Simpan ke Firestore di background
    _taskService.addTask(uid, task).catchError((e) {
      debugPrint('Error saving task: $e');
    });
  }

  void _addSubTask() {
    if (_subTaskCtrl.text.trim().isEmpty) return;
    setState(() {
      _subTasks.add(SubTask(id: _uuid.v4(), title: _subTaskCtrl.text.trim()));
      _subTaskCtrl.clear();
    });
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (d != null) {
      final t = await showTimePicker(context: context, initialTime: TimeOfDay.now());
      setState(() {
        _dueDate = t != null
            ? DateTime(d.year, d.month, d.day, t.hour, t.minute)
            : DateTime(d.year, d.month, d.day, 23, 59);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tambah Tugas'),
        actions: [
          TextButton(
            onPressed: _loading ? null : _save,
            child: _loading
                ? const SizedBox(
                    width: 18, height: 18,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Text('Simpan',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                  labelText: 'Judul Tugas *', prefixIcon: Icon(Icons.title)),
              validator: (v) => v == null || v.isEmpty ? 'Judul wajib diisi' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descCtrl,
              decoration: const InputDecoration(
                  labelText: 'Deskripsi (opsional)',
                  prefixIcon: Icon(Icons.description_outlined)),
              maxLines: 3,
            ),
            const SizedBox(height: 20),
            _sectionTitle('Prioritas'),
            const SizedBox(height: 8),
            Row(children: Priority.values.map((p) {
              final selected = _priority == p;
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _priority = p),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: selected ? Color(p.colorValue) : Color(p.colorValue).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Color(p.colorValue)),
                    ),
                    child: Text(p.label,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: selected ? Colors.white : Color(p.colorValue),
                            fontWeight: FontWeight.w600,
                            fontSize: 13)),
                  ),
                ),
              );
            }).toList()),
            const SizedBox(height: 20),
            _sectionTitle('Kategori'),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: TaskCategory.values.map((c) {
              final selected = _category == c;
              return GestureDetector(
                onTap: () => setState(() => _category = c),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: selected ? const Color(0xFFFFC107) : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: selected ? const Color(0xFFFFC107) : Colors.grey.shade300),
                  ),
                  child: Text('${c.icon} ${c.label}',
                      style: TextStyle(
                          color: selected ? Colors.white : Colors.black87, fontSize: 13)),
                ),
              );
            }).toList()),
            const SizedBox(height: 20),
            _sectionTitle('Tenggat Waktu'),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: _pickDate,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Row(children: [
                  const Icon(Icons.calendar_today_outlined, color: Color(0xFFFFC107)),
                  const SizedBox(width: 12),
                  Text(_dueDate != null ? _formatDt(_dueDate!) : 'Pilih tanggal & waktu',
                      style: TextStyle(color: _dueDate != null ? Colors.black87 : Colors.grey)),
                  const Spacer(),
                  if (_dueDate != null)
                    GestureDetector(
                      onTap: () => setState(() => _dueDate = null),
                      child: const Icon(Icons.close, size: 18, color: Colors.grey),
                    ),
                ]),
              ),
            ),
            const SizedBox(height: 20),
            _sectionTitle('Sub Tugas'),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _subTaskCtrl,
                  decoration: const InputDecoration(hintText: 'Tambah sub tugas...', isDense: true),
                  onSubmitted: (_) => _addSubTask(),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: _addSubTask,
                style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12)),
                child: const Icon(Icons.add, size: 20),
              ),
            ]),
            const SizedBox(height: 8),
            ..._subTasks.asMap().entries.map((e) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: const Icon(Icons.radio_button_unchecked, color: Color(0xFFFFC107)),
                  title: Text(e.value.title),
                  trailing: IconButton(
                    icon: const Icon(Icons.close, size: 18, color: Colors.grey),
                    onPressed: () => setState(() => _subTasks.removeAt(e.key)),
                  ),
                )),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) => Text(title,
      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: const Color(0xFFFFC107)));

  String _formatDt(DateTime d) {
    final months = ['Jan','Feb','Mar','Apr','Mei','Jun','Jul','Agu','Sep','Okt','Nov','Des'];
    return '${d.day} ${months[d.month - 1]} ${d.year} '
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }
}

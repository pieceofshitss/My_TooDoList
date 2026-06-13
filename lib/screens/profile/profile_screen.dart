import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/auth_service.dart';
import '../../services/task_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _authService = AuthService();
  final _taskService = TaskService();
  final _picker = ImagePicker();
  bool _uploadingPhoto = false;
  String? _localPhotoBase64;

  User? get user => FirebaseAuth.instance.currentUser;
  String get uid => user?.uid ?? '';

  Future<void> _pickAndUploadPhoto() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 50, maxWidth: 300, maxHeight: 300);
    if (picked == null) return;
    setState(() => _uploadingPhoto = true);
    try {
      final bytes = await picked.readAsBytes();
      final base64String = 'data:image/jpeg;base64,${base64Encode(bytes)}';
      await _authService.updatePhotoUrl(uid, base64String);
      setState(() => _localPhotoBase64 = base64String);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Foto berhasil diperbarui ✓'), backgroundColor: Colors.green));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e'), backgroundColor: Colors.red));
    } finally {
      setState(() => _uploadingPhoto = false);
    }
  }

  Widget _buildAvatar(String? photoUrl, {double radius = 44}) {
    if (_uploadingPhoto) return CircleAvatar(radius: radius, backgroundColor: const Color(0xFF2A2A2A), child: const CircularProgressIndicator(color: Color(0xFFFFC107)));
    final src = _localPhotoBase64 ?? photoUrl;
    if (src != null && src.startsWith('data:image')) {
      return CircleAvatar(radius: radius, backgroundColor: const Color(0xFF2A2A2A), backgroundImage: MemoryImage(base64Decode(src.split(',').last)));
    }
    if (src != null && src.startsWith('http')) {
      return CircleAvatar(radius: radius, backgroundColor: const Color(0xFF2A2A2A), backgroundImage: NetworkImage(src));
    }
    return CircleAvatar(radius: radius, backgroundColor: const Color(0xFF2A2A2A),
      child: Text((user?.displayName ?? 'U').substring(0, 1).toUpperCase(),
        style: TextStyle(fontSize: radius * 0.8, color: const Color(0xFFFFC107), fontWeight: FontWeight.bold)));
  }

  void _showNotificationSettings() {
    bool taskReminder = true;
    bool deadlineAlert = true;
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade700, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 20),
            const Text("Pengaturan Notifikasi", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 16),
            Container(margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), decoration: BoxDecoration(color: const Color(0xFF2A2A2A), borderRadius: BorderRadius.circular(12)), child: Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text("Pengingat Tugas", style: TextStyle(color: Colors.white, fontSize: 15)), const Text("Notifikasi sebelum deadline", style: TextStyle(color: Colors.grey, fontSize: 12))])), Switch(value: taskReminder, onChanged: (v) => setModal(() => taskReminder = v), activeColor: const Color(0xFFFFC107))])),
            Container(margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), decoration: BoxDecoration(color: const Color(0xFF2A2A2A), borderRadius: BorderRadius.circular(12)), child: Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text("Alert Deadline", style: TextStyle(color: Colors.white, fontSize: 15)), const Text("Notifikasi saat tugas terlambat", style: TextStyle(color: Colors.grey, fontSize: 12))])), Switch(value: deadlineAlert, onChanged: (v) => setModal(() => deadlineAlert = v), activeColor: const Color(0xFFFFC107))])),
          ]),
        ),
      ),
    );
  }

  void _showHelp() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade700, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 20),
          const Text("Bantuan", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 16),
          Container(margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: const Color(0xFF2A2A2A), borderRadius: BorderRadius.circular(12)), child: Row(children: [const Icon(Icons.add_task, color: Color(0xFFFFC107), size: 22), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text("Tambah Tugas", style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)), const Text("Tap tombol Tambah Tugas di halaman utama", style: TextStyle(color: Colors.grey, fontSize: 12))]))])),
          Container(margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: const Color(0xFF2A2A2A), borderRadius: BorderRadius.circular(12)), child: Row(children: [const Icon(Icons.check_circle_outline, color: Color(0xFFFFC107), size: 22), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text("Selesaikan Tugas", style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)), const Text("Tap lingkaran di kiri tugas untuk menandai selesai", style: TextStyle(color: Colors.grey, fontSize: 12))]))])),
          Container(margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: const Color(0xFF2A2A2A), borderRadius: BorderRadius.circular(12)), child: Row(children: [const Icon(Icons.filter_list, color: Color(0xFFFFC107), size: 22), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text("Filter Tugas", style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)), const Text("Gunakan tab Semua/Belum/Selesai untuk menyaring", style: TextStyle(color: Colors.grey, fontSize: 12))]))])),
        ]),
      ),
    );
  }

  void _showEditProfile() {
    final nameCtrl = TextEditingController(text: user?.displayName ?? '');
    showModalBottomSheet(
      context: context, isScrollControlled: true,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(left: 24, right: 24, top: 24, bottom: MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade700, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 20),
          const Text('Edit Profil', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: () { Navigator.pop(ctx); _pickAndUploadPhoto(); },
            child: Stack(alignment: Alignment.bottomRight, children: [
              _buildAvatar(user?.photoURL),
              Container(padding: const EdgeInsets.all(6), decoration: const BoxDecoration(color: Color(0xFFFFC107), shape: BoxShape.circle), child: const Icon(Icons.camera_alt, size: 14, color: Colors.black)),
            ]),
          ),
          const SizedBox(height: 8),
          const Text('Tap foto untuk ganti', style: TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 20),
          TextField(
            controller: nameCtrl, style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Nama', labelStyle: const TextStyle(color: Colors.grey),
              prefixIcon: const Icon(Icons.person_outline, color: Colors.grey),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF333333))),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFFFC107))),
              filled: true, fillColor: const Color(0xFF2A2A2A),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFFC107), foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              onPressed: () async {
                final name = nameCtrl.text.trim();
                if (name.isEmpty) return;
                await user?.updateDisplayName(name);
                await user?.reload();
                if (ctx.mounted) Navigator.pop(ctx);
                setState(() {});
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profil berhasil diperbarui ✓'), backgroundColor: Colors.green));
              },
              child: const Text('Simpan', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('users').doc(uid).snapshots(),
        builder: (context, userSnap) {
          final userData = userSnap.data?.data() as Map<String, dynamic>?;
          final photoUrl = userData?['photoUrl'] as String?;
          return FutureBuilder<Map<String, int>>(
            future: _taskService.getStats(uid),
            builder: (context, snap) {
              final stats = snap.data ?? {};
              final total = stats['total'] ?? 0;
              final completed = stats['completed'] ?? 0;
              final progress = total == 0 ? 0.0 : completed / total;
              return CustomScrollView(
                physics: const ClampingScrollPhysics(),
                slivers: [
                  SliverAppBar(
                    backgroundColor: const Color(0xFF1E1E1E),
                    title: const Text('Profil Saya', style: TextStyle(color: Colors.white)),
                    iconTheme: const IconThemeData(color: Colors.white),
                    pinned: true,
                    expandedHeight: 280,
                    flexibleSpace: FlexibleSpaceBar(
                      background: Container(
                        color: const Color(0xFF1E1E1E),
                        padding: const EdgeInsets.only(top: 80, bottom: 16),
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Stack(children: [
                            _buildAvatar(photoUrl),
                            Positioned(bottom: 0, right: 0,
                              child: GestureDetector(
                                onTap: _pickAndUploadPhoto,
                                child: Container(padding: const EdgeInsets.all(6), decoration: const BoxDecoration(color: Color(0xFFFFC107), shape: BoxShape.circle), child: const Icon(Icons.camera_alt, size: 14, color: Colors.black)),
                              ),
                            ),
                          ]),
                          const SizedBox(height: 12),
                          Text(user?.displayName ?? 'Pengguna', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                          const SizedBox(height: 4),
                          Text(user?.email ?? '', style: const TextStyle(color: Colors.grey, fontSize: 14)),
                          const SizedBox(height: 12),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Column(children: [
                              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                                const Text('Completion Rate', style: TextStyle(color: Colors.grey, fontSize: 12)),
                                Text('${(progress * 100).toInt()}%', style: const TextStyle(color: Color(0xFFFFC107), fontWeight: FontWeight.bold, fontSize: 12)),
                              ]),
                              const SizedBox(height: 6),
                              ClipRRect(borderRadius: BorderRadius.circular(10),
                                child: LinearProgressIndicator(value: progress, backgroundColor: const Color(0xFF2A2A2A), valueColor: const AlwaysStoppedAnimation(Color(0xFFFFC107)), minHeight: 8)),
                            ]),
                          ),
                        ]),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('Statistik Tugas', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
                        const SizedBox(height: 12),
                        Row(children: [
                          _StatCard('Total', stats['total']?.toString() ?? '0', const Color(0xFFFFC107)),
                          const SizedBox(width: 10),
                          _StatCard('Selesai', stats['completed']?.toString() ?? '0', const Color(0xFF03DAC6)),
                          const SizedBox(width: 10),
                          _StatCard('Belum', stats['pending']?.toString() ?? '0', const Color(0xFFFF9800)),
                        ]),
                        const SizedBox(height: 10),
                        Row(children: [
                          _StatCard('Terlambat', stats['overdue']?.toString() ?? '0', const Color(0xFFCF6679)),
                          const SizedBox(width: 10),
                          _StatCard('Hari Ini', stats['today']?.toString() ?? '0', const Color(0xFF64B5F6)),
                          const SizedBox(width: 10),
                          _StatCard('Prioritas', stats['high']?.toString() ?? '0', const Color(0xFFFF7043)),
                        ]),
                        const SizedBox(height: 24),
                        _MenuItem(icon: Icons.person_outline, label: 'Edit Profil', onTap: _showEditProfile),
                        _MenuItem(icon: Icons.notifications_outlined, label: 'Pengaturan Notifikasi', onTap: _showNotificationSettings),
                        _MenuItem(icon: Icons.help_outline, label: 'Bantuan', onTap: _showHelp),
                        const SizedBox(height: 16),
                        SizedBox(width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final confirm = await showDialog<bool>(context: context,
                                builder: (ctx) => AlertDialog(
                                  backgroundColor: const Color(0xFF1E1E1E),
                                  title: const Text('Keluar', style: TextStyle(color: Colors.white)),
                                  content: const Text('Yakin ingin keluar?', style: TextStyle(color: Colors.grey)),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal', style: TextStyle(color: Colors.grey))),
                                    TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Keluar', style: TextStyle(color: Color(0xFFCF6679)))),
                                  ],
                                ),
                              );
                              if (confirm == true) {
                                await _authService.signOut();
                                if (context.mounted) Navigator.pushReplacementNamed(context, '/login');
                              }
                            },
                            icon: const Icon(Icons.logout, color: Color(0xFFCF6679)),
                            label: const Text('Keluar dari Akun', style: TextStyle(color: Color(0xFFCF6679), fontSize: 15)),
                            style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0xFFCF6679)), padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                          ),
                        ),
                        const SizedBox(height: 32),
                      ]),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label, value;
  final Color color;
  const _StatCard(this.label, this.value, this.color);
  @override
  Widget build(BuildContext context) {
    return Expanded(child: Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withOpacity(0.3))),
      child: Column(children: [
        Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 2),
        Text(label, textAlign: TextAlign.center, style: TextStyle(color: color, fontSize: 11)),
      ]),
    ));
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _MenuItem({required this.icon, required this.label, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(color: const Color(0xFF1E1E1E), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF2A2A2A))),
      child: ListTile(leading: Icon(icon, color: const Color(0xFFFFC107)), title: Text(label, style: const TextStyle(fontSize: 15, color: Colors.white)), trailing: const Icon(Icons.chevron_right, color: Colors.grey), onTap: onTap),
    );
  }
}

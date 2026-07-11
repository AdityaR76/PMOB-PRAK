import 'package:flutter/material.dart';
import '../models/admin.dart';
import '../services/admin_service.dart';
import 'admin_users_page.dart';
import 'admin_modul_page.dart';
import 'admin_laporan_page.dart';
import 'admin_profil_page.dart';

class AdminHomePage extends StatefulWidget {
  const AdminHomePage({super.key});

  @override
  State<AdminHomePage> createState() => _AdminHomePageState();
}

class _AdminHomePageState extends State<AdminHomePage> {
  late Future<AdminStats> _statsFuture;
  late Future<List<AdminActivity>> _activityFuture;

  @override
  void initState() {
    super.initState();
    _statsFuture = AdminService.getStats();
    _activityFuture = AdminService.getRecentActivity();
  }

  Future<void> _refreshAll() async {
    setState(() {
      _statsFuture = AdminService.getStats();
      _activityFuture = AdminService.getRecentActivity();
    });
    await Future.wait([_statsFuture, _activityFuture]);
  }

  String _waktuRelatif(DateTime waktu) {
    final diff = DateTime.now().difference(waktu);
    if (diff.inMinutes < 1) return "Baru saja";
    if (diff.inMinutes < 60) return "${diff.inMinutes} menit lalu";
    if (diff.inHours < 24) return "${diff.inHours} jam lalu";
    return "${diff.inDays} hari lalu";
  }

  Future<void> _bukaBroadcastDialog() async {
    final judulController = TextEditingController();
    final pesanController = TextEditingController();
    bool isSending = false;

    await showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            Future<void> kirim() async {
              if (judulController.text.trim().isEmpty ||
                  pesanController.text.trim().isEmpty) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text('Judul & pesan wajib diisi')),
                );
                return;
              }
              setDialogState(() => isSending = true);
              try {
                await AdminService.kirimBroadcast(
                  judulController.text.trim(),
                  pesanController.text.trim(),
                );
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Broadcast berhasil dikirim')),
                );
              } catch (e) {
                setDialogState(() => isSending = false);
                if (!ctx.mounted) return;
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(content: Text('Gagal mengirim: $e')),
                );
              }
            }

            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text("Broadcast ke Semua Pengguna"),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: judulController,
                    decoration: const InputDecoration(labelText: "Judul"),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: pesanController,
                    maxLines: 4,
                    decoration: const InputDecoration(labelText: "Pesan"),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text("Batal"),
                ),
                ElevatedButton(
                  onPressed: isSending ? null : kirim,
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                  child: isSending
                      ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : const Text("Kirim", style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F7EC),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 0,
        selectedItemColor: Colors.green,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        onTap: (index) {
          if (index == 1) {
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => const AdminUsersPage()));
          } else if (index == 2) {
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => const AdminModulPage()));
          } else if (index == 3) {
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => const AdminProfilPage()));
          }
        },
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_outlined), label: "Home"),
          BottomNavigationBarItem(
              icon: Icon(Icons.people_outline), label: "Users"),
          BottomNavigationBarItem(
              icon: Icon(Icons.article_outlined), label: "Content"),
          BottomNavigationBarItem(
              icon: Icon(Icons.person_outline), label: "Profil"),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: Colors.green,
          onRefresh: _refreshAll,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                /// HEADER
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: const [
                    Icon(Icons.menu, size: 24),
                    Text("Admin Dashboard",
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    Icon(Icons.notifications_outlined, size: 26),
                  ],
                ),

                const SizedBox(height: 20),

                /// STATISTIK
                const Text("Ringkasan Sistem",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),

                const SizedBox(height: 12),

                FutureBuilder<AdminStats>(
                  future: _statsFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 30),
                        child: Center(
                          child: CircularProgressIndicator(color: Colors.green),
                        ),
                      );
                    }

                    if (snapshot.hasError) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          "Gagal memuat statistik: ${snapshot.error}",
                          style: const TextStyle(color: Colors.red, fontSize: 12),
                        ),
                      );
                    }

                    final s = snapshot.data!;
                    return Column(
                      children: [
                        _statCard("Total Pengguna", "${s.totalUsers}",
                            Icons.people_outline,
                            "${s.totalPetani} petani • ${s.totalKonsultan} konsultan"),
                        const SizedBox(height: 10),
                        _statCard("Konsultasi Aktif", "${s.activeConsultations}",
                            Icons.chat_bubble_outline,
                            "Sedang berlangsung saat ini"),
                        const SizedBox(height: 10),
                        _statCard("Modul Edukasi", "${s.totalModul}",
                            Icons.upload_file_outlined,
                            "Total konten tersedia"),
                      ],
                    );
                  },
                ),

                const SizedBox(height: 25),

                /// RECENT ACTIVITY
                const Text("Recent Activity",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),

                const SizedBox(height: 12),

                FutureBuilder<List<AdminActivity>>(
                  future: _activityFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 30),
                        child: Center(
                          child: CircularProgressIndicator(color: Colors.green),
                        ),
                      );
                    }

                    if (snapshot.hasError) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          "Gagal memuat aktivitas: ${snapshot.error}",
                          style: const TextStyle(color: Colors.red, fontSize: 12),
                        ),
                      );
                    }

                    final aktivitas = snapshot.data ?? [];
                    if (aktivitas.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Text("Belum ada aktivitas.",
                            style: TextStyle(color: Colors.grey)),
                      );
                    }

                    return Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          for (int i = 0; i < aktivitas.length; i++) ...[
                            _activityItem(aktivitas[i]),
                            if (i != aktivitas.length - 1) _divider(),
                          ],
                        ],
                      ),
                    );
                  },
                ),

                const SizedBox(height: 25),

                /// QUICK ACTIONS
                const Text("Quick Actions",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),

                const SizedBox(height: 12),

                _quickAction(
                  Icons.add_circle_outline,
                  "Add New Article",
                  "Publish latest farming tips",
                  Colors.green,
                  filled: true,
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const AdminModulPage())),
                ),
                const SizedBox(height: 10),
                _quickAction(
                  Icons.people_outline,
                  "Manage Experts",
                  "Verify and assign consultants",
                  Colors.green,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                      const AdminUsersPage(filterAwal: 'konsultan'),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                _quickAction(
                  Icons.bar_chart_outlined,
                  "Generate Report",
                  "Lihat ringkasan penggunaan aplikasi",
                  Colors.green,
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const AdminLaporanPage())),
                ),
                const SizedBox(height: 10),
                _quickAction(
                  Icons.email_outlined,
                  "Broadcast Pengumuman",
                  "Kirim pengumuman ke semua pengguna",
                  Colors.green,
                  onTap: _bukaBroadcastDialog,
                ),

                const SizedBox(height: 20),

                /// SYSTEM HEALTH
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A1A2E),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("System Health",
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15)),
                      SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.circle, size: 10, color: Colors.green),
                          SizedBox(width: 6),
                          Text("Terhubung ke Supabase",
                              style: TextStyle(color: Colors.green, fontSize: 13)),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _statCard(String label, String value, IconData icon, String keterangan) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: Colors.green, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(color: Colors.black54, fontSize: 13)),
                const SizedBox(height: 2),
                Text(value,
                    style:
                    const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                const SizedBox(height: 2),
                Text(keterangan,
                    style: const TextStyle(color: Colors.grey, fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _activityItem(AdminActivity a) {
    IconData icon;
    Color iconBg;
    Color iconColor;
    switch (a.tipe) {
      case 'user_baru':
        icon = Icons.person_add_outlined;
        iconBg = Colors.green.shade100;
        iconColor = Colors.green;
        break;
      case 'modul_baru':
        icon = Icons.article_outlined;
        iconBg = Colors.blue.shade50;
        iconColor = Colors.blue;
        break;
      default:
        icon = Icons.chat_bubble_outline;
        iconBg = Colors.purple.shade50;
        iconColor = Colors.purple;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.judul,
                    style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                const SizedBox(height: 3),
                Text("${_waktuRelatif(a.waktu)} • ${a.subjudul}",
                    style: const TextStyle(color: Colors.grey, fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider() => Divider(
      height: 1, thickness: 0.5, color: Colors.grey.shade200,
      indent: 16, endIndent: 16);

  Widget _quickAction(
      IconData icon,
      String title,
      String subtitle,
      Color color, {
        bool filled = false,
        VoidCallback? onTap,
      }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: filled ? color : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: filled ? null : Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Icon(icon, color: filled ? Colors.white : color, size: 24),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          color: filled ? Colors.white : Colors.black,
                          fontWeight: FontWeight.bold,
                          fontSize: 14)),
                  Text(subtitle,
                      style: TextStyle(
                          color: filled ? Colors.white70 : Colors.black54,
                          fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
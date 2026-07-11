import 'package:flutter/material.dart';
import '../models/admin.dart';
import '../services/admin_service.dart';

class AdminLaporanPage extends StatefulWidget {
  const AdminLaporanPage({super.key});

  @override
  State<AdminLaporanPage> createState() => _AdminLaporanPageState();
}

class _AdminLaporanPageState extends State<AdminLaporanPage> {
  late Future<AdminStats> _statsFuture;
  late Future<Map<String, int>> _tambahanFuture;

  @override
  void initState() {
    super.initState();
    _statsFuture = AdminService.getStats();
    _tambahanFuture = AdminService.getLaporanTambahan();
  }

  Future<void> _refresh() async {
    setState(() {
      _statsFuture = AdminService.getStats();
      _tambahanFuture = AdminService.getLaporanTambahan();
    });
    await Future.wait([_statsFuture, _tambahanFuture]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F7EC),
      appBar: AppBar(
        backgroundColor: Colors.green,
        leading: const BackButton(color: Colors.white),
        title: const Text("Laporan Penggunaan",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        centerTitle: true,
        elevation: 0,
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: Colors.green,
          onRefresh: _refresh,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: FutureBuilder(
              future: Future.wait([_statsFuture, _tambahanFuture]),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 60),
                    child: Center(child: CircularProgressIndicator(color: Colors.green)),
                  );
                }
                if (snapshot.hasError) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 30),
                    child: Center(
                      child: Text("Gagal memuat laporan: ${snapshot.error}",
                          style: const TextStyle(color: Colors.red)),
                    ),
                  );
                }

                final stats = snapshot.data![0] as AdminStats;
                final tambahan = snapshot.data![1] as Map<String, int>;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Pengguna",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _kartuAngka(
                              "Petani", stats.totalPetani, Icons.agriculture, Colors.green),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _kartuAngka(
                              "Konsultan", stats.totalKonsultan, Icons.support_agent, Colors.blue),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Text("Aktivitas Aplikasi",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _kartuAngka("Konsultasi Aktif", stats.activeConsultations,
                              Icons.chat_bubble_outline, Colors.purple),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _kartuAngka("Total Pesan", tambahan['totalPesan'] ?? 0,
                              Icons.message_outlined, Colors.indigo),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _kartuAngka("Modul Edukasi", stats.totalModul,
                              Icons.menu_book, Colors.teal),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _kartuAngka("Diagnosis Hama", tambahan['totalDiagnosis'] ?? 0,
                              Icons.bug_report_outlined, Colors.orange),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _kartuAngka("Jadwal Tanam Dibuat", tambahan['totalJadwalTanam'] ?? 0,
                        Icons.calendar_month_outlined, Colors.brown, lebar: true),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.info_outline, color: Colors.green),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              "Data di atas diambil langsung dari database secara real-time. "
                                  "Fitur ekspor CSV/PDF bisa ditambahkan kalau dibutuhkan.",
                              style: TextStyle(color: Colors.black87, fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _kartuAngka(String label, int value, IconData icon, Color color, {bool lebar = false}) {
    return Container(
      width: lebar ? double.infinity : null,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 10),
          Text("$value", style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
        ],
      ),
    );
  }
}
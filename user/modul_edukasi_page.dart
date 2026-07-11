import 'package:flutter/material.dart';
import '../home_page.dart';
import '../models/modul_edukasi.dart';
import '../services/modul_edukasi_service.dart';
import 'konsultasi_page.dart';
import 'profil_page.dart';

class ModulEdukasiPage extends StatefulWidget {
  const ModulEdukasiPage({super.key});

  @override
  State<ModulEdukasiPage> createState() => _ModulEdukasiPageState();
}

class _ModulEdukasiPageState extends State<ModulEdukasiPage> {
  static const List<String> _daftarKategori = [
    "Dasar Pertanian",
    "Teknik Irigasi",
    "Manajemen Tanam",
  ];

  String _kategoriTerpilih = _daftarKategori.first;

  late Future<ModulEdukasi?> _popularFuture;
  late Future<List<ModulEdukasi>> _modulFuture;

  @override
  void initState() {
    super.initState();
    _popularFuture = ModulEdukasiService.getModulTerpopuler();
    _modulFuture = ModulEdukasiService.getModul(kategori: _kategoriTerpilih);
  }

  void _pilihKategori(String kategori) {
    if (kategori == _kategoriTerpilih) return;
    setState(() {
      _kategoriTerpilih = kategori;
      _modulFuture = ModulEdukasiService.getModul(kategori: kategori);
    });
  }

  Future<void> _refreshAll() async {
    setState(() {
      _popularFuture = ModulEdukasiService.getModulTerpopuler();
      _modulFuture = ModulEdukasiService.getModul(kategori: _kategoriTerpilih);
    });
    await Future.wait([_popularFuture, _modulFuture]);
  }

  Future<void> _bukaDetailModul(ModulEdukasi modul) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: CircularProgressIndicator(color: Colors.green),
      ),
    );

    try {
      final materi = await ModulEdukasiService.getMateri(modul.id);
      if (!context.mounted) return;
      Navigator.pop(context); // tutup loading

      showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(modul.judul),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (modul.deskripsi != null && modul.deskripsi!.isNotEmpty) ...[
                  Text(
                    modul.deskripsi!,
                    style: const TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 16),
                ],
                if (materi.isEmpty)
                  const Text(
                    "Materi untuk modul ini belum tersedia.",
                    style: TextStyle(color: Colors.grey),
                  )
                else
                  for (final m in materi) ...[
                    Text(
                      "${m.urutan}. ${m.judul}",
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(m.konten),
                    const SizedBox(height: 15),
                  ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text("Tutup"),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      Navigator.pop(context); // tutup loading
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat materi: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F2),

      /// BOTTOM NAVIGATION
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 1,
        selectedItemColor: Colors.green,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        onTap: (index) {
          if (index == 1) return; // sudah di halaman ini
          if (index == 0) {
            Navigator.pushReplacement(context,
                MaterialPageRoute(builder: (_) => const HomePage()));
          } else if (index == 2) {
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => const KonsultasiPage()));
          } else if (index == 3) {
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => const ProfilPage()));
          }
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            label: "Beranda",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.menu_book),
            label: "Edukasi",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.chat_bubble_outline),
            label: "Konsultasi",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: "Profil",
          ),
        ],
      ),

      body: SafeArea(
        child: RefreshIndicator(
          color: Colors.green,
          onRefresh: _refreshAll,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                /// APP BAR
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back),
                        onPressed: () => Navigator.pop(context),
                      ),
                      const Text(
                        "Modul Edukasi",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const Padding(
                        padding: EdgeInsets.only(right: 12),
                        child: Icon(Icons.search),
                      ),
                    ],
                  ),
                ),

                /// CATEGORY TABS
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _daftarKategori
                          .map((k) => GestureDetector(
                        onTap: () => _pilihKategori(k),
                        child: _categoryTab(k, k == _kategoriTerpilih),
                      ))
                          .toList(),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                /// POPULAR COURSE BANNER
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: FutureBuilder<ModulEdukasi?>(
                    future: _popularFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return Container(
                          height: 150,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade200,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: const CircularProgressIndicator(
                            color: Colors.green,
                            strokeWidth: 2,
                          ),
                        );
                      }

                      final populer = snapshot.data;
                      if (populer == null) return const SizedBox.shrink();

                      return GestureDetector(
                        onTap: () => _bukaDetailModul(populer),
                        child: Container(
                          height: 150,
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            color: Colors.grey.shade700,
                            image: populer.gambarUrl != null
                                ? DecorationImage(
                              image: NetworkImage(populer.gambarUrl!),
                              fit: BoxFit.cover,
                              opacity: 0.7,
                              onError: (_, __) {},
                            )
                                : null,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.green,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  "TERPOPULER",
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                              const Spacer(),
                              Text(
                                populer.judul,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "${populer.jumlahMateri} Materi • Tingkat ${populer.tingkat}",
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 25),

                /// COURSE HEADER
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    "Kursus $_kategoriTerpilih",
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),

                const SizedBox(height: 15),

                /// COURSE GRID
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: FutureBuilder<List<ModulEdukasi>>(
                    future: _modulFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 40),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: Colors.green,
                              strokeWidth: 2,
                            ),
                          ),
                        );
                      }

                      if (snapshot.hasError) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          child: Column(
                            children: [
                              Text(
                                "Gagal memuat modul: ${snapshot.error}",
                                style: const TextStyle(color: Colors.red, fontSize: 12),
                              ),
                              TextButton(
                                onPressed: () => setState(() {
                                  _modulFuture = ModulEdukasiService.getModul(
                                      kategori: _kategoriTerpilih);
                                }),
                                child: const Text("Coba lagi"),
                              ),
                            ],
                          ),
                        );
                      }

                      final daftarModul = snapshot.data ?? [];
                      if (daftarModul.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 30),
                          child: Center(
                            child: Text(
                              "Belum ada modul di kategori ini.",
                              style: TextStyle(color: Colors.grey),
                            ),
                          ),
                        );
                      }

                      return GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 16,
                        childAspectRatio: 0.75,
                        children: daftarModul
                            .map((m) => _courseCard(context, m))
                            .toList(),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _categoryTab(String title, bool active) {
    return Padding(
      padding: const EdgeInsets.only(right: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: active ? Colors.green : Colors.grey,
              fontWeight: active ? FontWeight.bold : FontWeight.normal,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 5),
          Container(
            height: 2,
            width: 70,
            color: active ? Colors.green : Colors.transparent,
          ),
        ],
      ),
    );
  }

  Widget _courseCard(BuildContext context, ModulEdukasi modul) {
    return GestureDetector(
      onTap: () => _bukaDetailModul(modul),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              Container(
                height: 120,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  color: Colors.green.shade100,
                  image: modul.gambarUrl != null
                      ? DecorationImage(
                    image: NetworkImage(modul.gambarUrl!),
                    fit: BoxFit.cover,
                    onError: (_, __) {},
                  )
                      : null,
                ),
                child: modul.gambarUrl == null
                    ? const Center(
                  child: Icon(Icons.school_outlined,
                      size: 32, color: Colors.green),
                )
                    : null,
              ),
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.bookmark_border,
                      size: 16, color: Colors.grey),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            modul.judul,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Text(
                "${modul.jumlahMateri} Materi",
                style: const TextStyle(color: Colors.green, fontSize: 12),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.star, color: Colors.orange, size: 13),
              Text(
                modul.rating.toStringAsFixed(1),
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
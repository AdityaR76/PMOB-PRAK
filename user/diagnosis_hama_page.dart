import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'konsultasi_page.dart';
import 'profil_page.dart';
import '../home_page.dart';
import '../models/diagnosis.dart';
import '../services/diagnosis_service.dart';

class DiagnosisHamaPage extends StatefulWidget {
  const DiagnosisHamaPage({super.key});

  @override
  State<DiagnosisHamaPage> createState() => _DiagnosisHamaPageState();
}

class _DiagnosisHamaPageState extends State<DiagnosisHamaPage> {
  static const List<String> _daftarTanaman = [
    "Padi",
    "Jagung",
    "Cabai",
    "Tomat",
    "Kentang",
    "Bawang Merah",
    "Kedelai",
    "Lainnya",
  ];

  String? _tanamanTerpilih;
  final Set<String> _gejalaTerpilih = {};
  bool _isDiagnosing = false;

  late Future<List<Gejala>> _gejalaFuture;
  Future<List<DiagnosisReferensi>>? _referensiFuture;
  late Future<List<RiwayatDiagnosis>> _riwayatFuture;

  static const int _riwayatPerHalaman = 5;
  int _halamanRiwayat = 0;

  @override
  void initState() {
    super.initState();
    _gejalaFuture = DiagnosisService.getGejala();
    _referensiFuture = DiagnosisService.getDiagnosisReferensi();
    _loadRiwayat();
  }

  void _loadRiwayat() {
    _riwayatFuture = DiagnosisService.getRiwayat(
      limit: _riwayatPerHalaman,
      offset: _halamanRiwayat * _riwayatPerHalaman,
    );
  }

  void _gantiHalamanRiwayat(int halamanBaru) {
    if (halamanBaru < 0) return;
    setState(() {
      _halamanRiwayat = halamanBaru;
      _loadRiwayat();
    });
  }

  Future<void> _refreshAll() async {
    setState(() {
      _gejalaFuture = DiagnosisService.getGejala();
      _referensiFuture = DiagnosisService.getDiagnosisReferensi();
      _loadRiwayat();
    });
    await Future.wait([_gejalaFuture, _referensiFuture!, _riwayatFuture]);
  }

  /// tingkat/status -> (label yang ditampilkan, warna)
  (String, Color) _statusMeta(String status) {
    switch (status) {
      case 'berat':
      case 'perlu_tindakan':
        return ("Tindakan diperlukan", Colors.red);
      case 'sedang':
        return ("Perlu diperhatikan", Colors.orange);
      case 'ringan':
        return ("Kondisi ringan", Colors.blue);
      case 'sehat':
      default:
        return ("Kondisi Baik", Colors.green);
    }
  }

  Future<void> _jalankanDiagnosis(List<Gejala> semuaGejala) async {
    if (_tanamanTerpilih == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih jenis tanaman dulu ya')),
      );
      return;
    }
    if (_gejalaTerpilih.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Centang minimal satu gejala')),
      );
      return;
    }

    setState(() => _isDiagnosing = true);

    try {
      final semuaReferensi = await (_referensiFuture ??=
          DiagnosisService.getDiagnosisReferensi());

      final hasil = DiagnosisService.cariKecocokan(
        semuaReferensi,
        _gejalaTerpilih,
      );

      final namaGejalaTerpilih = semuaGejala
          .where((g) => _gejalaTerpilih.contains(g.id))
          .map((g) => g.gejala)
          .toList();

      final namaMasalah = hasil?.namaMasalah ?? "Tidak Ditemukan Kecocokan";
      final deskripsi = hasil?.deskripsi ??
          "Gejala yang kamu pilih belum cocok dengan data hama/penyakit yang ada. Bisa jadi tanaman sehat, atau gejalanya perlu dicek lebih lanjut.";
      final tindakan = hasil?.tindakan ??
          "Kalau gejala berlanjut atau makin parah, coba konsultasikan ke ahli lewat fitur Konsultasi.";
      final status = hasil?.tingkat ?? 'sehat';

      await DiagnosisService.simpanRiwayat(
        tanaman: _tanamanTerpilih!,
        gejalaTerpilihNama: namaGejalaTerpilih,
        namaMasalah: namaMasalah,
        status: status,
        deskripsi: deskripsi,
        tindakan: tindakan,
      );

      if (!mounted) return;
      setState(() {
        _isDiagnosing = false;
        _halamanRiwayat = 0;
        _loadRiwayat();
      });

      _tampilkanHasil(namaMasalah, deskripsi, tindakan, status);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isDiagnosing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menjalankan diagnosis: $e')),
      );
    }
  }

  void _tampilkanHasil(
      String namaMasalah,
      String deskripsi,
      String tindakan,
      String status,
      ) {
    final meta = _statusMeta(status);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Icon(Icons.circle, size: 10, color: meta.$2),
                      const SizedBox(width: 6),
                      Text(
                        meta.$1,
                        style: TextStyle(color: meta.$2, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    namaMasalah,
                    style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Text(deskripsi, style: const TextStyle(color: Colors.black87)),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Tindakan yang disarankan",
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(tindakan),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        setState(() => _gejalaTerpilih.clear());
                      },
                      child: const Text("Selesai", style: TextStyle(color: Colors.white)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff2f2f2),

      /// Bottom Navigation
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 1,
        selectedItemColor: Colors.green,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        onTap: (index) {
          if (index == 1) return; // sudah di halaman ini
          if (index == 0) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const HomePage()),
            );
          } else if (index == 2) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const KonsultasiPage()),
            );
          } else if (index == 3) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProfilPage()),
            );
          }
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            label: "Beranda",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bug_report),
            label: "Diagnosis",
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
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                /// HEADER
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Text(
                      "Diagnosis Hama",
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const Icon(Icons.info_outline),
                  ],
                ),

                const SizedBox(height: 10),

                /// TITLE
                const Text(
                  "Diagnosis Baru",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const Text(
                  "Pilih tanaman & centang gejala yang terlihat",
                  style: TextStyle(color: Colors.grey),
                ),

                const SizedBox(height: 15),

                /// CARD PILIH TANAMAN + CHECKLIST GEJALA
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Jenis Tanaman",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: _tanamanTerpilih,
                        hint: const Text("Pilih tanaman"),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: const Color(0xFFF5F7F2),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        items: _daftarTanaman
                            .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                            .toList(),
                        onChanged: (value) {
                          setState(() => _tanamanTerpilih = value);
                        },
                      ),

                      const SizedBox(height: 18),

                      const Text(
                        "Gejala yang Terlihat",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        "Centang semua yang sesuai dengan kondisi tanamanmu",
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                      const SizedBox(height: 8),

                      FutureBuilder<List<Gejala>>(
                        future: _gejalaFuture,
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 20),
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
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              child: Column(
                                children: [
                                  Text(
                                    "Gagal memuat daftar gejala: ${snapshot.error}",
                                    style: const TextStyle(color: Colors.red, fontSize: 12),
                                  ),
                                  TextButton(
                                    onPressed: () => setState(() {
                                      _gejalaFuture = DiagnosisService.getGejala();
                                    }),
                                    child: const Text("Coba lagi"),
                                  ),
                                ],
                              ),
                            );
                          }

                          final semuaGejala = snapshot.data ?? [];
                          if (semuaGejala.isEmpty) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 16),
                              child: Text(
                                "Belum ada data gejala di database.",
                                style: TextStyle(color: Colors.grey),
                              ),
                            );
                          }

                          return Column(
                            children: semuaGejala.map((g) {
                              final checked = _gejalaTerpilih.contains(g.id);
                              return CheckboxListTile(
                                value: checked,
                                onChanged: (val) {
                                  setState(() {
                                    if (val == true) {
                                      _gejalaTerpilih.add(g.id);
                                    } else {
                                      _gejalaTerpilih.remove(g.id);
                                    }
                                  });
                                },
                                activeColor: Colors.green,
                                controlAffinity: ListTileControlAffinity.leading,
                                contentPadding: EdgeInsets.zero,
                                dense: true,
                                title: Text(g.gejala, style: const TextStyle(fontSize: 14)),
                              );
                            }).toList(),
                          );
                        },
                      ),

                      const SizedBox(height: 8),

                      /// BUTTON DIAGNOSIS
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: _isDiagnosing
                              ? null
                              : () async {
                            final semuaGejala = await _gejalaFuture;
                            if (!mounted) return;
                            _jalankanDiagnosis(semuaGejala);
                          },
                          icon: _isDiagnosing
                              ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                              : const Icon(Icons.fact_check_outlined),
                          label: Text(_isDiagnosing ? "Menganalisis..." : "Diagnosis Sekarang"),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                /// HEADER RIWAYAT
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "Riwayat Diagnosis",
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      "Halaman ${_halamanRiwayat + 1}",
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                FutureBuilder<List<RiwayatDiagnosis>>(
                  future: _riwayatFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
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
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          "Gagal memuat riwayat: ${snapshot.error}",
                          style: const TextStyle(color: Colors.red, fontSize: 12),
                        ),
                      );
                    }

                    final riwayat = snapshot.data ?? [];
                    final adaSebelumnya = _halamanRiwayat > 0;
                    final adaSelanjutnya = riwayat.length == _riwayatPerHalaman;

                    if (riwayat.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Column(
                          children: [
                            Text(
                              _halamanRiwayat == 0
                                  ? "Belum ada riwayat diagnosis."
                                  : "Tidak ada data di halaman ini.",
                              style: const TextStyle(color: Colors.grey),
                            ),
                            if (adaSebelumnya) ...[
                              const SizedBox(height: 6),
                              TextButton(
                                onPressed: () =>
                                    _gantiHalamanRiwayat(_halamanRiwayat - 1),
                                child: const Text(
                                  "Kembali ke halaman sebelumnya",
                                  style: TextStyle(color: Colors.green),
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    }

                    return Column(
                      children: [
                        ...riwayat.map((r) => _diagnosisItem(r)),
                        if (adaSebelumnya || adaSelanjutnya) ...[
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              TextButton.icon(
                                onPressed: adaSebelumnya
                                    ? () => _gantiHalamanRiwayat(
                                    _halamanRiwayat - 1)
                                    : null,
                                icon: const Icon(Icons.chevron_left, size: 18),
                                label: const Text("Sebelumnya"),
                              ),
                              TextButton.icon(
                                onPressed: adaSelanjutnya
                                    ? () => _gantiHalamanRiwayat(
                                    _halamanRiwayat + 1)
                                    : null,
                                icon: const Icon(Icons.chevron_right, size: 18),
                                label: const Text("Selanjutnya"),
                                iconAlignment: IconAlignment.end,
                              ),
                            ],
                          ),
                        ],
                      ],
                    );
                  },
                ),

                const SizedBox(height: 10),

                /// TIPS DIAGNOSIS
                Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.green.shade200),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.lightbulb_outline, color: Colors.green),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Tips Diagnosis",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            Text(
                              "Semakin banyak gejala yang kamu centang dengan tepat, semakin akurat hasil diagnosisnya.",
                              style: TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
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

  /// ITEM RIWAYAT
  Widget _diagnosisItem(RiwayatDiagnosis r) {
    final meta = _statusMeta(r.status);
    final tanggal = DateFormat('dd MMM yyyy', 'id_ID').format(r.createdAt);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 25,
            backgroundColor: meta.$2.withOpacity(0.15),
            child: Icon(Icons.bug_report_outlined, color: meta.$2),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  r.namaMasalah,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  "${r.tanaman} • $tanggal",
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
                Row(
                  children: [
                    Icon(Icons.circle, size: 8, color: meta.$2),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        meta.$1,
                        style: TextStyle(color: meta.$2, fontSize: 12),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
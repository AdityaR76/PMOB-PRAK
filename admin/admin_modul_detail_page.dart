import 'package:flutter/material.dart';
import '../models/modul_edukasi.dart';
import '../services/modul_edukasi_service.dart';

class AdminModulDetailPage extends StatefulWidget {
  final ModulEdukasi modul;

  const AdminModulDetailPage({super.key, required this.modul});

  @override
  State<AdminModulDetailPage> createState() => _AdminModulDetailPageState();
}

class _AdminModulDetailPageState extends State<AdminModulDetailPage> {
  late Future<List<MateriModul>> _materiFuture;

  @override
  void initState() {
    super.initState();
    _materiFuture = ModulEdukasiService.getMateri(widget.modul.id);
  }

  void _reload() {
    setState(() {
      _materiFuture = ModulEdukasiService.getMateri(widget.modul.id);
    });
  }

  Future<void> _bukaFormMateri({MateriModul? materi, required int urutanBaru}) async {
    final judulController = TextEditingController(text: materi?.judul ?? '');
    final kontenController = TextEditingController(text: materi?.konten ?? '');
    bool isSaving = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            Future<void> simpan() async {
              if (judulController.text.trim().isEmpty ||
                  kontenController.text.trim().isEmpty) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text('Judul & isi materi wajib diisi')),
                );
                return;
              }
              setSheetState(() => isSaving = true);
              try {
                if (materi == null) {
                  await ModulEdukasiService.tambahMateri(
                    modulId: widget.modul.id,
                    urutan: urutanBaru,
                    judul: judulController.text.trim(),
                    konten: kontenController.text.trim(),
                  );
                } else {
                  await ModulEdukasiService.updateMateri(
                    materi.id,
                    judul: judulController.text.trim(),
                    konten: kontenController.text.trim(),
                  );
                }
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                _reload();
              } catch (e) {
                setSheetState(() => isSaving = false);
                if (!ctx.mounted) return;
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(content: Text('Gagal menyimpan: $e')),
                );
              }
            }

            return Padding(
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
                    Text(
                      materi == null ? "Tambah Materi" : "Edit Materi",
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: judulController,
                      decoration: const InputDecoration(labelText: "Judul Materi"),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: kontenController,
                      maxLines: 5,
                      decoration: const InputDecoration(labelText: "Isi Materi"),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isSaving ? null : simpan,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: isSaving
                            ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                            : Text(materi == null ? "Tambah Materi" : "Simpan Perubahan",
                            style: const TextStyle(color: Colors.white)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _hapusMateri(MateriModul materi) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Hapus Materi"),
        content: Text('Yakin mau hapus "${materi.judul}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Batal")),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Hapus", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      await ModulEdukasiService.hapusMateri(materi.id, widget.modul.id);
      _reload();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghapus: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F7EC),
      appBar: AppBar(
        backgroundColor: Colors.green,
        leading: const BackButton(color: Colors.white),
        title: Text(widget.modul.judul,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        centerTitle: true,
        elevation: 0,
      ),
      floatingActionButton: FutureBuilder<List<MateriModul>>(
        future: _materiFuture,
        builder: (context, snapshot) {
          final urutanBaru = (snapshot.data?.length ?? 0) + 1;
          return FloatingActionButton(
            backgroundColor: Colors.green,
            onPressed: () => _bukaFormMateri(urutanBaru: urutanBaru),
            child: const Icon(Icons.add, color: Colors.white),
          );
        },
      ),
      body: SafeArea(
        child: FutureBuilder<List<MateriModul>>(
          future: _materiFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: Colors.green));
            }
            if (snapshot.hasError) {
              return Center(
                child: Text("Gagal memuat materi: ${snapshot.error}",
                    style: const TextStyle(color: Colors.red)),
              );
            }
            final daftar = snapshot.data ?? [];
            if (daftar.isEmpty) {
              return const Center(
                child: Text("Belum ada materi. Tekan + untuk menambah.",
                    style: TextStyle(color: Colors.grey)),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: daftar.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final m = daftar[index];
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: Colors.green.shade100,
                        child: Text("${m.urutan}",
                            style: TextStyle(
                                color: Colors.green.shade800, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(m.judul,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                            Text(m.konten,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.grey, fontSize: 12)),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, size: 20),
                        onPressed: () => _bukaFormMateri(materi: m, urutanBaru: m.urutan),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 20, color: Colors.red),
                        onPressed: () => _hapusMateri(m),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
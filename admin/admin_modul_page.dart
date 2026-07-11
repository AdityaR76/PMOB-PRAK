import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/modul_edukasi.dart';
import '../services/modul_edukasi_service.dart';
import 'admin_modul_detail_page.dart';

class AdminModulPage extends StatefulWidget {
  const AdminModulPage({super.key});

  @override
  State<AdminModulPage> createState() => _AdminModulPageState();
}

class _AdminModulPageState extends State<AdminModulPage> {
  static const List<String> _kategoriOptions = [
    "Dasar Pertanian",
    "Teknik Irigasi",
    "Manajemen Tanam",
  ];
  static const List<String> _tingkatOptions = ["Dasar", "Menengah", "Lanjutan"];

  final ImagePicker _picker = ImagePicker();
  late Future<List<ModulEdukasi>> _modulFuture;

  @override
  void initState() {
    super.initState();
    _modulFuture = ModulEdukasiService.getModul();
  }

  void _reload() {
    setState(() {
      _modulFuture = ModulEdukasiService.getModul();
    });
  }

  /// Tampilkan pilihan sumber foto (kamera / galeri)
  Future<ImageSource?> _pilihSumberFoto() {
    return showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text("Pilih Gambar Modul",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text("Ambil dari Kamera"),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text("Pilih dari Galeri"),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  /// Upload bytes gambar ke Supabase Storage bucket `modul-edukasi`,
  /// kembalikan public URL-nya.
  Future<String> _uploadGambarModul(Uint8List bytes, String ext) async {
    final fileName = '${DateTime.now().millisecondsSinceEpoch}.$ext';
    final path = 'covers/$fileName';
    final storage = Supabase.instance.client.storage.from('modul-edukasi');

    await storage.uploadBinary(
      path,
      bytes,
      fileOptions: const FileOptions(upsert: true),
    );

    return '${storage.getPublicUrl(path)}?t=${DateTime.now().millisecondsSinceEpoch}';
  }

  Future<void> _bukaFormModul({ModulEdukasi? modul}) async {
    final judulController = TextEditingController(text: modul?.judul ?? '');
    final deskripsiController =
    TextEditingController(text: modul?.deskripsi ?? '');
    String kategori = modul?.kategori ?? _kategoriOptions.first;
    String tingkat = modul?.tingkat ?? _tingkatOptions.first;
    double rating = modul?.rating ?? 4.5;
    bool terpopuler = modul?.terpopuler ?? false;
    bool isSaving = false;
    bool isUploadingGambar = false;
    String? gambarUrl = modul?.gambarUrl; // url final (lama atau baru)
    Uint8List? gambarPreviewBytes; // preview lokal setelah baru dipilih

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
            Future<void> pilihGambar() async {
              final source = await _pilihSumberFoto();
              if (source == null) return;

              final picked = await _picker.pickImage(
                source: source,
                maxWidth: 1000,
                imageQuality: 80,
              );
              if (picked == null) return;

              setSheetState(() => isUploadingGambar = true);
              try {
                final bytes = await picked.readAsBytes();
                final ext = picked.path.split('.').last;
                final url = await _uploadGambarModul(bytes, ext);
                setSheetState(() {
                  gambarUrl = url;
                  gambarPreviewBytes = bytes;
                  isUploadingGambar = false;
                });
              } catch (e) {
                setSheetState(() => isUploadingGambar = false);
                if (!ctx.mounted) return;
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(content: Text('Gagal upload gambar: $e')),
                );
              }
            }

            Future<void> simpan() async {
              if (judulController.text.trim().isEmpty) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text('Judul wajib diisi')),
                );
                return;
              }
              setSheetState(() => isSaving = true);
              try {
                if (modul == null) {
                  await ModulEdukasiService.tambahModul(
                    judul: judulController.text.trim(),
                    kategori: kategori,
                    tingkat: tingkat,
                    rating: rating,
                    terpopuler: terpopuler,
                    deskripsi: deskripsiController.text.trim().isEmpty
                        ? null
                        : deskripsiController.text.trim(),
                    gambarUrl: gambarUrl,
                  );
                } else {
                  await ModulEdukasiService.updateModul(
                    modul.id,
                    judul: judulController.text.trim(),
                    kategori: kategori,
                    tingkat: tingkat,
                    rating: rating,
                    terpopuler: terpopuler,
                    deskripsi: deskripsiController.text.trim().isEmpty
                        ? null
                        : deskripsiController.text.trim(),
                    gambarUrl: gambarUrl,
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
                    Text(
                      modul == null ? "Tambah Modul" : "Edit Modul",
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: judulController,
                      decoration: const InputDecoration(labelText: "Judul Modul"),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: kategori,
                      decoration: const InputDecoration(labelText: "Kategori"),
                      items: _kategoriOptions
                          .map((k) => DropdownMenuItem(value: k, child: Text(k)))
                          .toList(),
                      onChanged: (v) => setSheetState(() => kategori = v!),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: tingkat,
                      decoration: const InputDecoration(labelText: "Tingkat"),
                      items: _tingkatOptions
                          .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                          .toList(),
                      onChanged: (v) => setSheetState(() => tingkat = v!),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Text("Rating:"),
                        Expanded(
                          child: Slider(
                            value: rating,
                            min: 1,
                            max: 5,
                            divisions: 8,
                            activeColor: Colors.green,
                            label: rating.toStringAsFixed(1),
                            onChanged: (v) => setSheetState(() => rating = v),
                          ),
                        ),
                        Text(rating.toStringAsFixed(1)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: deskripsiController,
                      maxLines: 3,
                      decoration: const InputDecoration(labelText: "Deskripsi (opsional)"),
                    ),
                    const SizedBox(height: 12),
                    const Text("Gambar Cover", style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: isUploadingGambar ? null : pilihGambar,
                      child: Container(
                        height: 140,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F7F2),
                          borderRadius: BorderRadius.circular(12),
                          image: gambarPreviewBytes != null
                              ? DecorationImage(
                            image: MemoryImage(gambarPreviewBytes!),
                            fit: BoxFit.cover,
                          )
                              : (gambarUrl != null
                              ? DecorationImage(
                            image: NetworkImage(gambarUrl!),
                            fit: BoxFit.cover,
                            onError: (_, __) {},
                          )
                              : null),
                        ),
                        child: isUploadingGambar
                            ? const Center(
                          child: CircularProgressIndicator(color: Colors.green),
                        )
                            : (gambarUrl == null && gambarPreviewBytes == null)
                            ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(Icons.add_photo_alternate_outlined,
                                color: Colors.grey, size: 32),
                            SizedBox(height: 6),
                            Text("Ketuk untuk pilih gambar",
                                style: TextStyle(color: Colors.grey, fontSize: 12)),
                          ],
                        )
                            : Align(
                          alignment: Alignment.bottomRight,
                          child: Container(
                            margin: const EdgeInsets.all(8),
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(
                              color: Colors.green,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.edit,
                                color: Colors.white, size: 16),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: Colors.green,
                      value: terpopuler,
                      title: const Text("Tandai sebagai Terpopuler"),
                      onChanged: (v) => setSheetState(() => terpopuler = v),
                    ),
                    const SizedBox(height: 12),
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
                            : Text(modul == null ? "Tambah Modul" : "Simpan Perubahan",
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

  Future<void> _hapusModul(ModulEdukasi modul) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Hapus Modul"),
        content: Text('Yakin mau hapus "${modul.judul}"? Semua materinya juga akan terhapus.'),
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
      await ModulEdukasiService.hapusModul(modul.id);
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
        title: const Text("Kelola Modul Edukasi",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        centerTitle: true,
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.green,
        onPressed: () => _bukaFormModul(),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: SafeArea(
        child: FutureBuilder<List<ModulEdukasi>>(
          future: _modulFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: Colors.green));
            }
            if (snapshot.hasError) {
              return Center(
                child: Text("Gagal memuat modul: ${snapshot.error}",
                    style: const TextStyle(color: Colors.red)),
              );
            }
            final daftar = snapshot.data ?? [];
            if (daftar.isEmpty) {
              return const Center(
                child: Text("Belum ada modul. Tekan + untuk menambah.",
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
                  child: InkWell(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AdminModulDetailPage(modul: m),
                      ),
                    ).then((_) => _reload()),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.menu_book, color: Colors.green),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(m.judul,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold, fontSize: 14)),
                                  ),
                                  if (m.terpopuler)
                                    const Padding(
                                      padding: EdgeInsets.only(left: 4),
                                      child: Icon(Icons.star, color: Colors.orange, size: 16),
                                    ),
                                ],
                              ),
                              Text("${m.kategori} • ${m.jumlahMateri} materi • ${m.tingkat}",
                                  style: const TextStyle(color: Colors.grey, fontSize: 11)),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, size: 20),
                          onPressed: () => _bukaFormModul(modul: m),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 20, color: Colors.red),
                          onPressed: () => _hapusModul(m),
                        ),
                      ],
                    ),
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
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/admin.dart';
import '../services/admin_service.dart';

class AdminProfilPage extends StatefulWidget {
  const AdminProfilPage({super.key});

  @override
  State<AdminProfilPage> createState() => _AdminProfilPageState();
}

class _AdminProfilPageState extends State<AdminProfilPage> {
  final supabase = Supabase.instance.client;
  final ImagePicker _picker = ImagePicker();

  late Future<AdminUserProfile?> _profilFuture;

  final _namaController = TextEditingController();
  final _noHpController = TextEditingController();
  final _alamatController = TextEditingController();

  String? _emailTampil;
  String? _fotoProfilUrl;
  bool _isSaving = false;
  bool _isLoggingOut = false;
  bool _isUploadingPhoto = false;

  @override
  void initState() {
    super.initState();
    _profilFuture = _muatProfil();
  }

  Future<AdminUserProfile?> _muatProfil() async {
    final profil = await AdminService.getMyProfile();
    if (profil != null) {
      _namaController.text = profil.nama;
      _noHpController.text = profil.noHp ?? '';
      _alamatController.text = profil.alamat ?? '';
      _emailTampil = profil.email;
      _fotoProfilUrl = profil.fotoProfil;
    }
    return profil;
  }

  /// Tampilkan pilihan sumber foto (kamera / galeri)
  Future<void> _showPhotoSourceSheet(String userId) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text("Ganti Foto Profil",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text("Ambil dari Kamera"),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text("Pilih dari Galeri"),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );

    if (source != null) {
      _pickAndUploadPhoto(source, userId);
    }
  }

  /// Ambil gambar, upload ke Supabase Storage bucket `avatars`,
  /// lalu simpan URL publiknya ke kolom `foto_profil` di tabel `profiles`
  Future<void> _pickAndUploadPhoto(ImageSource source, String userId) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 800,
        imageQuality: 80,
      );
      if (picked == null) return;

      setState(() => _isUploadingPhoto = true);

      final bytes = await picked.readAsBytes();
      final ext = picked.path.split('.').last;
      final fileName = 'profile.$ext';
      final path = '$userId/$fileName';

      await supabase.storage.from('avatars').uploadBinary(
        path,
        bytes,
        fileOptions: const FileOptions(upsert: true),
      );

      final publicUrl =
          '${supabase.storage.from('avatars').getPublicUrl(path)}?t=${DateTime.now().millisecondsSinceEpoch}';

      await supabase
          .from('profiles')
          .update({'foto_profil': publicUrl}).eq('id', userId);

      if (!mounted) return;
      setState(() {
        _fotoProfilUrl = publicUrl;
        _isUploadingPhoto = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Foto profil berhasil diperbarui")),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isUploadingPhoto = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Gagal upload foto: $e")),
      );
    }
  }

  Future<void> _simpanPerubahan(AdminUserProfile profilLama) async {
    if (_namaController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama tidak boleh kosong')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await AdminService.updateUserProfile(
        profilLama.id,
        nama: _namaController.text.trim(),
        role: profilLama.role,
        email: profilLama.email,
        noHp: _noHpController.text.trim().isEmpty
            ? null
            : _noHpController.text.trim(),
        alamat: _alamatController.text.trim().isEmpty
            ? null
            : _alamatController.text.trim(),
        fotoProfil: _fotoProfilUrl,
      );
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _profilFuture = _muatProfil();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil berhasil diperbarui')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan: $e')),
      );
    }
  }

  Future<void> _keluar() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Keluar"),
        content: const Text("Yakin mau keluar dari akun admin?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Batal"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Keluar", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    setState(() => _isLoggingOut = true);
    try {
      await supabase.auth.signOut();
      if (!mounted) return;
      Navigator.of(context)
          .pushNamedAndRemoveUntil('/login', (route) => false);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoggingOut = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal keluar: $e')),
      );
    }
  }

  @override
  void dispose() {
    _namaController.dispose();
    _noHpController.dispose();
    _alamatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F7EC),
      appBar: AppBar(
        backgroundColor: Colors.green,
        leading: const BackButton(color: Colors.white),
        title: const Text("Profil Admin",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        centerTitle: true,
        elevation: 0,
      ),
      body: SafeArea(
        child: FutureBuilder<AdminUserProfile?>(
          future: _profilFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: Colors.green));
            }
            if (snapshot.hasError) {
              return Center(
                child: Text("Gagal memuat profil: ${snapshot.error}",
                    style: const TextStyle(color: Colors.red)),
              );
            }
            final profil = snapshot.data;
            if (profil == null) {
              return const Center(
                child: Text("Profil tidak ditemukan.", style: TextStyle(color: Colors.grey)),
              );
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  GestureDetector(
                    onTap: _isUploadingPhoto
                        ? null
                        : () => _showPhotoSourceSheet(profil.id),
                    child: Stack(
                      children: [
                        CircleAvatar(
                          radius: 44,
                          backgroundColor: Colors.green.shade100,
                          backgroundImage: _fotoProfilUrl != null
                              ? NetworkImage(_fotoProfilUrl!)
                              : null,
                          child: _fotoProfilUrl == null
                              ? Text(
                            profil.nama.isNotEmpty
                                ? profil.nama[0].toUpperCase()
                                : "?",
                            style: TextStyle(
                              fontSize: 32,
                              color: Colors.green.shade800,
                              fontWeight: FontWeight.bold,
                            ),
                          )
                              : null,
                        ),
                        if (_isUploadingPhoto)
                          const Positioned.fill(
                            child: CircleAvatar(
                              radius: 44,
                              backgroundColor: Colors.black45,
                              child: SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(
                              color: Colors.green,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.edit, color: Colors.white, size: 16),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(profil.nama,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  if (_emailTampil != null)
                    Text(_emailTampil!, style: const TextStyle(color: Colors.grey)),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.purple.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text("Admin",
                        style: TextStyle(
                            color: Colors.purple, fontWeight: FontWeight.w600, fontSize: 12)),
                  ),

                  const SizedBox(height: 24),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("Edit Profil",
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _namaController,
                          decoration: const InputDecoration(labelText: "Nama"),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _noHpController,
                          decoration: const InputDecoration(labelText: "No. HP"),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _alamatController,
                          decoration: const InputDecoration(labelText: "Alamat"),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _isSaving ? null : () => _simpanPerubahan(profil),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: _isSaving
                                ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                                : const Text("Simpan Perubahan",
                                style: TextStyle(color: Colors.white)),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _isLoggingOut ? null : _keluar,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: _isLoggingOut
                          ? const SizedBox(
                        height: 16,
                        width: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.red,
                        ),
                      )
                          : const Icon(Icons.logout, size: 18),
                      label: const Text("Keluar"),
                    ),
                  ),

                  const SizedBox(height: 16),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
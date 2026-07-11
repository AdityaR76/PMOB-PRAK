import 'dart:async';
import 'package:flutter/material.dart';
import '../models/admin.dart';
import '../services/admin_service.dart';

class AdminUsersPage extends StatefulWidget {
  final String? filterAwal;

  const AdminUsersPage({super.key, this.filterAwal});

  @override
  State<AdminUsersPage> createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends State<AdminUsersPage> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  String? _roleFilter;
  String _searchQuery = '';

  late Future<List<AdminUserProfile>> _usersFuture;

  static const Map<String, String> _roleLabel = {
    'petani': 'Petani',
    'konsultan': 'Konsultan',
    'admin': 'Admin',
  };

  @override
  void initState() {
    super.initState();
    _roleFilter = widget.filterAwal;
    _loadUsers();
  }

  void _loadUsers() {
    _usersFuture =
        AdminService.getAllUsers(role: _roleFilter, search: _searchQuery);
  }

  void _onSearchChanged(String value) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      setState(() {
        _searchQuery = value;
        _loadUsers();
      });
    });
  }

  void _pilihFilter(String? role) {
    setState(() {
      _roleFilter = role;
      _loadUsers();
    });
  }

  Future<void> _bukaDetail(AdminUserProfile user) async {
    final namaController = TextEditingController(text: user.nama);
    final emailController = TextEditingController(text: user.email ?? '');
    final noHpController = TextEditingController(text: user.noHp ?? '');
    final alamatController = TextEditingController(text: user.alamat ?? '');
    String roleTerpilih = user.role;
    bool isSaving = false;
    bool isDeleting = false;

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
              if (namaController.text.trim().isEmpty) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text('Nama tidak boleh kosong')),
                );
                return;
              }
              setSheetState(() => isSaving = true);
              try {
                await AdminService.updateUserProfile(
                  user.id,
                  nama: namaController.text.trim(),
                  role: roleTerpilih,
                  email: emailController.text.trim().isEmpty
                      ? null
                      : emailController.text.trim(),
                  noHp: noHpController.text.trim().isEmpty
                      ? null
                      : noHpController.text.trim(),
                  alamat: alamatController.text.trim().isEmpty
                      ? null
                      : alamatController.text.trim(),
                  fotoProfil: user.fotoProfil,
                );
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                setState(_loadUsers);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Data pengguna berhasil diperbarui')),
                );
              } catch (e) {
                setSheetState(() => isSaving = false);
                if (!ctx.mounted) return;
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(content: Text('Gagal menyimpan: $e')),
                );
              }
            }

            Future<void> hapus() async {
              final confirm = await showDialog<bool>(
                context: ctx,
                builder: (dctx) => AlertDialog(
                  title: const Text("Hapus Pengguna"),
                  content: Text(
                    'Yakin mau hapus data "${user.nama}"? '
                        'Semua data terkait (konsultasi, riwayat, dll) miliknya '
                        'juga akan ikut terhapus. Tindakan ini tidak bisa dibatalkan.\n\n'
                        'Catatan: ini hanya menghapus data profil aplikasi, '
                        'akun login (auth) perlu dihapus terpisah lewat Supabase Dashboard.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dctx, false),
                      child: const Text("Batal"),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(dctx, true),
                      child: const Text("Hapus", style: TextStyle(color: Colors.red)),
                    ),
                  ],
                ),
              );
              if (confirm != true) return;

              setSheetState(() => isDeleting = true);
              try {
                await AdminService.deleteUserProfile(user.id);
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                setState(_loadUsers);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Pengguna berhasil dihapus')),
                );
              } catch (e) {
                setSheetState(() => isDeleting = false);
                if (!ctx.mounted) return;
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(content: Text('Gagal menghapus: $e')),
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
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: Colors.green.shade100,
                          backgroundImage: user.fotoProfil != null
                              ? NetworkImage(user.fotoProfil!)
                              : null,
                          child: user.fotoProfil == null
                              ? Text(
                            user.nama.isNotEmpty
                                ? user.nama[0].toUpperCase()
                                : "?",
                            style: TextStyle(
                              color: Colors.green.shade800,
                              fontWeight: FontWeight.bold,
                            ),
                          )
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text("Edit Pengguna",
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: namaController,
                      decoration: const InputDecoration(labelText: "Nama"),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: emailController,
                      decoration: const InputDecoration(labelText: "Email"),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: noHpController,
                      decoration: const InputDecoration(labelText: "No. HP"),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: alamatController,
                      decoration: const InputDecoration(labelText: "Alamat"),
                    ),
                    const SizedBox(height: 16),
                    const Text("Role", style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: _roleLabel.entries.map((entry) {
                        final selected = roleTerpilih == entry.key;
                        return ChoiceChip(
                          label: Text(entry.value),
                          selected: selected,
                          selectedColor: Colors.green,
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : Colors.black87,
                          ),
                          onSelected: (_) =>
                              setSheetState(() => roleTerpilih = entry.key),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: (isSaving || isDeleting) ? null : simpan,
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
                            : const Text("Simpan Perubahan",
                            style: TextStyle(color: Colors.white)),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: (isSaving || isDeleting) ? null : hapus,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          side: const BorderSide(color: Colors.red),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: isDeleting
                            ? const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.red,
                          ),
                        )
                            : const Icon(Icons.delete_outline, size: 18),
                        label: const Text("Hapus Pengguna"),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F7EC),
      appBar: AppBar(
        backgroundColor: Colors.green,
        leading: const BackButton(color: Colors.white),
        title: const Text("Kelola Pengguna",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        centerTitle: true,
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                decoration: InputDecoration(
                  hintText: "Cari nama pengguna...",
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _filterChip("Semua", null),
                  const SizedBox(width: 8),
                  _filterChip("Petani", "petani"),
                  const SizedBox(width: 8),
                  _filterChip("Konsultan", "konsultan"),
                  const SizedBox(width: 8),
                  _filterChip("Admin", "admin"),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: FutureBuilder<List<AdminUserProfile>>(
                  future: _usersFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(color: Colors.green),
                      );
                    }

                    if (snapshot.hasError) {
                      return Center(
                        child: Text(
                          "Gagal memuat pengguna: ${snapshot.error}",
                          style: const TextStyle(color: Colors.red, fontSize: 12),
                        ),
                      );
                    }

                    final users = snapshot.data ?? [];
                    if (users.isEmpty) {
                      return const Center(
                        child: Text("Tidak ada pengguna ditemukan.",
                            style: TextStyle(color: Colors.grey)),
                      );
                    }

                    return ListView.separated(
                      itemCount: users.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final u = users[index];
                        return _userTile(u);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _filterChip(String label, String? value) {
    final selected = _roleFilter == value;
    return GestureDetector(
      onTap: () => _pilihFilter(value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? Colors.green : Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : Colors.black87,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _userTile(AdminUserProfile u) {
    Color roleColor;
    switch (u.role) {
      case 'konsultan':
        roleColor = Colors.blue;
        break;
      case 'admin':
        roleColor = Colors.purple;
        break;
      default:
        roleColor = Colors.green;
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: InkWell(
        onTap: () => _bukaDetail(u),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: Colors.green.shade100,
              backgroundImage:
              u.fotoProfil != null ? NetworkImage(u.fotoProfil!) : null,
              child: u.fotoProfil == null
                  ? Text(
                u.nama.isNotEmpty ? u.nama[0].toUpperCase() : "?",
                style: TextStyle(
                    color: Colors.green.shade800, fontWeight: FontWeight.bold),
              )
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(u.nama,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  if (u.email != null)
                    Text(u.email!,
                        style: const TextStyle(color: Colors.grey, fontSize: 12)),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: roleColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _roleLabel[u.role] ?? u.role,
                style: TextStyle(color: roleColor, fontSize: 11, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
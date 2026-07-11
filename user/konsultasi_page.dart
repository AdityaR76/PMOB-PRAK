import 'dart:async';
import 'package:flutter/material.dart';
import 'chat_page.dart';
import 'modul_edukasi_page.dart';
import 'profil_page.dart';
import '../home_page.dart';
import '../models/expert.dart';
import '../services/consultation_service.dart';

class KonsultasiPage extends StatefulWidget {
  const KonsultasiPage({super.key});

  @override
  State<KonsultasiPage> createState() => _KonsultasiPageState();
}

class _KonsultasiPageState extends State<KonsultasiPage> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  String _searchQuery = '';

  bool _isLoadingRole = true;
  String? _role; // 'petani' | 'konsultan' | dst

  Future<List<Consultant>>? _consultantsFuture;
  late Future<List<ActiveConsultation>> _activeFuture;

  bool get _isKonsultan => _role == 'konsultan';

  @override
  void initState() {
    super.initState();
    _activeFuture = ConsultationService.getActiveConsultations();
    _loadRole();
  }

  Future<void> _loadRole() async {
    try {
      final role = await ConsultationService.getCurrentUserRole();
      if (!mounted) return;
      setState(() {
        _role = role;
        _isLoadingRole = false;
        // konsultan tidak perlu daftar konsultan lain, cukup petani saja
        if (!_isKonsultan) {
          _consultantsFuture = ConsultationService.getConsultants();
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingRole = false);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      setState(() {
        _searchQuery = value;
        _consultantsFuture = ConsultationService.getConsultants(
          search: _searchQuery,
        );
      });
    });
  }

  Future<void> _refreshAll() async {
    setState(() {
      _activeFuture = ConsultationService.getActiveConsultations();
      if (!_isKonsultan) {
        _consultantsFuture = ConsultationService.getConsultants(
          search: _searchQuery,
        );
      }
    });
    await Future.wait([
      _activeFuture,
      if (_consultantsFuture != null) _consultantsFuture!,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7F2),
      appBar: AppBar(
        backgroundColor: Colors.green,
        leading: const BackButton(color: Colors.white),
        title: Text(
          _isKonsultan ? "Konsultasi Masuk" : "Konsultasi",
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
        elevation: 0,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 2,
        selectedItemColor: Colors.green,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        onTap: (index) {
          if (index == 2) return; // sudah di halaman Konsultasi
          if (index == 0) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const HomePage()),
            );
          } else if (index == 1) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ModulEdukasiPage()),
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
            icon: Icon(Icons.article_outlined),
            label: "Modul",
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
      body: _isLoadingRole
          ? const Center(
        child: CircularProgressIndicator(color: Colors.green),
      )
          : RefreshIndicator(
        color: Colors.green,
        onRefresh: _refreshAll,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: _isKonsultan
              ? _buildKonsultanView()
              : _buildPetaniView(),
        ),
      ),
    );
  }

  /// Tampilan untuk PETANI: bisa cari & mulai konsultasi baru dengan konsultan.
  Widget _buildPetaniView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSearchField(),
        const SizedBox(height: 24),
        _buildSectionHeader("Konsultasi Aktif"),
        const SizedBox(height: 10),
        _buildActiveConsultations(
          emptyText: "Belum ada konsultasi aktif. Yuk mulai chat konsultan!",
        ),
        const SizedBox(height: 24),
        _buildSectionHeader("Daftar Konsultan", showAction: false),
        const SizedBox(height: 10),
        _buildConsultantList(),
      ],
    );
  }

  /// Tampilan untuk KONSULTAN: cuma lihat konsultasi yang sudah
  /// diinisiasi oleh petani, tidak ada fitur "cari konsultan".
  Widget _buildKonsultanView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader("Konsultasi dari Petani", showAction: false),
        const SizedBox(height: 10),
        _buildActiveConsultations(
          emptyText: "Belum ada petani yang mengirim konsultasi.",
          asGrid: true,
        ),
      ],
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: _onSearchChanged,
      decoration: InputDecoration(
        hintText: "Cari nama konsultan...",
        prefixIcon: const Icon(Icons.search, color: Colors.grey),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, {bool showAction = true}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        if (showAction)
          const Text(
            "Lihat Semua",
            style: TextStyle(color: Colors.green, fontSize: 13),
          ),
      ],
    );
  }

  /// [asGrid] dipakai untuk tampilan konsultan: daftar konsultasi masuk
  /// ditampilkan sebagai list vertikal (bukan avatar horizontal kecil),
  /// karena ini adalah konten utama halaman, bukan sekadar ringkasan.
  Widget _buildActiveConsultations({
    required String emptyText,
    bool asGrid = false,
  }) {
    return FutureBuilder<List<ActiveConsultation>>(
      future: _activeFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return SizedBox(
            height: asGrid ? 200 : 90,
            child: const Center(
              child: CircularProgressIndicator(
                color: Colors.green,
                strokeWidth: 2,
              ),
            ),
          );
        }

        if (snapshot.hasError) {
          return _inlineError(
            "Gagal memuat konsultasi",
            onRetry: () => setState(() {
              _activeFuture = ConsultationService.getActiveConsultations();
            }),
          );
        }

        final list = snapshot.data ?? [];
        if (list.isEmpty) {
          if (!asGrid) {
            return Text(
              emptyText,
              style: const TextStyle(color: Colors.grey, fontSize: 13),
            );
          }
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: Column(
                children: [
                  Icon(Icons.chat_bubble_outline,
                      size: 44, color: Colors.grey[400]),
                  const SizedBox(height: 10),
                  Text(
                    emptyText,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                ],
              ),
            ),
          );
        }

        if (asGrid) {
          return Column(
            children:
            list.map((item) => _activeConsultationCard(context, item)).toList(),
          );
        }

        return SizedBox(
          height: 90,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(width: 14),
            itemBuilder: (context, index) {
              final item = list[index];
              return _activeUser(context, item);
            },
          ),
        );
      },
    );
  }

  Widget _buildConsultantList() {
    return FutureBuilder<List<Consultant>>(
      future: _consultantsFuture,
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
          return _inlineError(
            "Gagal memuat daftar konsultan",
            onRetry: () => setState(() {
              _consultantsFuture = ConsultationService.getConsultants(
                search: _searchQuery,
              );
            }),
          );
        }

        final consultants = snapshot.data ?? [];
        if (consultants.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 30),
            child: Center(
              child: Column(
                children: [
                  Icon(Icons.search_off, size: 40, color: Colors.grey[400]),
                  const SizedBox(height: 8),
                  const Text(
                    "Tidak ada konsultan yang ditemukan",
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            ),
          );
        }

        return Column(
          children: consultants
              .map((consultant) => _consultantCard(context, consultant))
              .toList(),
        );
      },
    );
  }

  Widget _inlineError(String message, {required VoidCallback onRetry}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        children: [
          Icon(Icons.wifi_off_rounded, color: Colors.red[300], size: 32),
          const SizedBox(height: 6),
          Text(message, style: const TextStyle(color: Colors.grey)),
          TextButton(
            onPressed: onRetry,
            child: const Text("Coba lagi", style: TextStyle(color: Colors.green)),
          ),
        ],
      ),
    );
  }

  Future<void> _startChat(BuildContext context, Consultant consultant) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: CircularProgressIndicator(color: Colors.green),
      ),
    );

    try {
      final consultationId =
      await ConsultationService.startOrGetConsultation(consultant.id);
      if (!context.mounted) return;
      Navigator.pop(context); // tutup loading dialog
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ChatPage(
            name: consultant.nama,
            consultationId: consultationId,
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      Navigator.pop(context); // tutup loading dialog
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memulai konsultasi: $e')),
      );
    }
  }

  Widget _avatar(String? photoUrl, String name, {double radius = 25}) {
    if (photoUrl != null && photoUrl.isNotEmpty) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: Colors.green.shade100,
        backgroundImage: NetworkImage(photoUrl),
      );
    }
    final initials = name.trim().isNotEmpty
        ? name.trim().substring(0, 1).toUpperCase()
        : "?";
    return CircleAvatar(
      radius: radius,
      backgroundColor: Colors.green.shade100,
      child: Text(
        initials,
        style: TextStyle(
          color: Colors.green.shade800,
          fontWeight: FontWeight.bold,
          fontSize: radius * 0.6,
        ),
      ),
    );
  }

  Widget _activeUser(BuildContext context, ActiveConsultation item) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ChatPage(
              name: item.consultantName,
              consultationId: item.id,
            ),
          ),
        );
      },
      child: SizedBox(
        width: 68,
        child: Column(
          children: [
            _avatar(item.photoUrl, item.consultantName),
            const SizedBox(height: 6),
            Text(
              item.consultantName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  /// Versi kartu vertikal untuk daftar konsultasi masuk (dipakai konsultan).
  Widget _activeConsultationCard(BuildContext context, ActiveConsultation item) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ChatPage(
              name: item.consultantName,
              consultationId: item.id,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            _avatar(item.photoUrl, item.consultantName),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.consultantName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  if (item.lastMessage.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      item.lastMessage,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ],
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  Widget _consultantCard(BuildContext context, Consultant consultant) {
    final subtitle = [
      if (consultant.alamat != null && consultant.alamat!.isNotEmpty)
        consultant.alamat!,
      if (consultant.noHp != null && consultant.noHp!.isNotEmpty)
        consultant.noHp!,
    ].join(' • ');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          _avatar(consultant.fotoProfil, consultant.nama),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  consultant.nama,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => _startChat(context, consultant),
            child: const Text(
              "Chat",
              style: TextStyle(fontSize: 12, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/admin.dart';

class AdminService {
  static final SupabaseClient _client = Supabase.instance.client;

  /// Ringkasan angka untuk kartu statistik di dashboard admin.
  static Future<AdminStats> getStats() async {
    final totalUsersRes =
    await _client.from('profiles').select().count(CountOption.exact);
    final petaniRes = await _client
        .from('profiles')
        .select()
        .eq('role', 'petani')
        .count(CountOption.exact);
    final konsultanRes = await _client
        .from('profiles')
        .select()
        .eq('role', 'konsultan')
        .count(CountOption.exact);
    final aktifRes = await _client
        .from('consultations')
        .select()
        .eq('status', 'active')
        .count(CountOption.exact);
    final modulRes =
    await _client.from('modul_edukasi').select().count(CountOption.exact);

    return AdminStats(
      totalUsers: totalUsersRes.count,
      totalPetani: petaniRes.count,
      totalKonsultan: konsultanRes.count,
      activeConsultations: aktifRes.count,
      totalModul: modulRes.count,
    );
  }

  /// Gabungan aktivitas terbaru: user baru daftar, modul baru ditambahkan,
  /// dan konsultasi yang baru diperbarui — diurutkan dari yang paling baru.
  static Future<List<AdminActivity>> getRecentActivity({int limit = 8}) async {
    final List<AdminActivity> semua = [];

    final userBaru = await _client
        .from('profiles')
        .select('nama, role, created_at')
        .order('created_at', ascending: false)
        .limit(limit);

    for (final u in userBaru) {
      final waktu = DateTime.tryParse(u['created_at']?.toString() ?? '');
      if (waktu == null) continue;
      semua.add(AdminActivity(
        judul: "Pengguna baru: ${u['nama']}",
        subjudul: "Mendaftar sebagai ${u['role']}",
        waktu: waktu,
        tipe: 'user_baru',
      ));
    }

    final modulBaru = await _client
        .from('modul_edukasi')
        .select('judul, kategori, created_at')
        .order('created_at', ascending: false)
        .limit(limit);

    for (final m in modulBaru) {
      final waktu = DateTime.tryParse(m['created_at']?.toString() ?? '');
      if (waktu == null) continue;
      semua.add(AdminActivity(
        judul: "Modul baru: ${m['judul']}",
        subjudul: "Kategori ${m['kategori']}",
        waktu: waktu,
        tipe: 'modul_baru',
      ));
    }

    final konsultasiBaru = await _client
        .from('consultations')
        .select('id, updated_at')
        .order('updated_at', ascending: false)
        .limit(limit);

    for (final c in konsultasiBaru) {
      final waktu = DateTime.tryParse(c['updated_at']?.toString() ?? '');
      if (waktu == null) continue;
      final idPendek = c['id'].toString().substring(0, 8);
      semua.add(AdminActivity(
        judul: "Konsultasi diperbarui",
        subjudul: "ID: $idPendek",
        waktu: waktu,
        tipe: 'konsultasi_baru',
      ));
    }

    semua.sort((a, b) => b.waktu.compareTo(a.waktu));
    return semua.take(limit).toList();
  }

  /// Daftar semua user, bisa difilter role dan/atau dicari namanya.
  static Future<List<AdminUserProfile>> getAllUsers({
    String? role,
    String? search,
  }) async {
    var query = _client.from('profiles').select();

    if (role != null && role.isNotEmpty) {
      query = query.eq('role', role);
    }
    if (search != null && search.trim().isNotEmpty) {
      query = query.ilike('nama', '%${search.trim()}%');
    }

    final data = await query.order('created_at', ascending: false);

    return (data as List)
        .map((e) => AdminUserProfile.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Ubah role seorang user (misal petani -> konsultan).
  static Future<void> updateUserRole(String userId, String newRole) async {
    await _client.from('profiles').update({'role': newRole}).eq('id', userId);
  }

  /// Update data profil user manapun (dipakai admin untuk edit user lain).
  static Future<void> updateUserProfile(
      String userId, {
        required String nama,
        required String role,
        String? email,
        String? noHp,
        String? alamat,
        String? fotoProfil,
      }) async {
    await _client.from('profiles').update({
      'nama': nama,
      'role': role,
      'email': email,
      'no_hp': noHp,
      'alamat': alamat,
      'foto_profil': fotoProfil,
    }).eq('id', userId);
  }

  /// Hapus baris profil user. CATATAN: ini cuma menghapus data profil
  /// aplikasi, BUKAN akun auth Supabase-nya (itu perlu service role key
  /// dari server/Edge Function, tidak bisa dari klien Flutter secara aman).
  static Future<void> deleteUserProfile(String userId) async {
    await _client.from('profiles').delete().eq('id', userId);
  }

  /// Ambil profil admin yang sedang login (buat halaman Profil admin).
  static Future<AdminUserProfile?> getMyProfile() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return null;

    final data =
    await _client.from('profiles').select().eq('id', userId).maybeSingle();

    return data != null ? AdminUserProfile.fromJson(data) : null;
  }

  /// Kirim broadcast/pengumuman ke semua user (disimpan di tabel `broadcasts`).
  static Future<void> kirimBroadcast(String judul, String pesan) async {
    final adminId = _client.auth.currentUser?.id;
    if (adminId == null) {
      throw Exception('Kamu harus login sebagai admin');
    }

    await _client.from('broadcasts').insert({
      'judul': judul,
      'pesan': pesan,
      'dikirim_oleh': adminId,
    });
  }

  /// Statistik tambahan untuk halaman Laporan.
  static Future<Map<String, int>> getLaporanTambahan() async {
    final diagnosisRes = await _client
        .from('riwayat_diagnosis')
        .select()
        .count(CountOption.exact);
    final jadwalRes =
    await _client.from('jadwal_tanam').select().count(CountOption.exact);
    final pesanRes =
    await _client.from('messages').select().count(CountOption.exact);

    return {
      'totalDiagnosis': diagnosisRes.count,
      'totalJadwalTanam': jadwalRes.count,
      'totalPesan': pesanRes.count,
    };
  }
}
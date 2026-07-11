import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/modul_edukasi.dart';

class ModulEdukasiService {
  static final SupabaseClient _client = Supabase.instance.client;

  /// Ambil daftar modul, bisa difilter per kategori.
  static Future<List<ModulEdukasi>> getModul({String? kategori}) async {
    var query = _client.from('modul_edukasi').select();

    if (kategori != null && kategori.trim().isNotEmpty) {
      query = query.eq('kategori', kategori.trim());
    }

    final data = await query.order('created_at', ascending: false);

    return (data as List)
        .map((e) => ModulEdukasi.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Ambil satu modul yang ditandai terpopuler, untuk banner di atas.
  static Future<ModulEdukasi?> getModulTerpopuler() async {
    final data = await _client
        .from('modul_edukasi')
        .select()
        .eq('terpopuler', true)
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();

    return data != null ? ModulEdukasi.fromJson(data) : null;
  }

  /// Ambil modul yang paling baru dibuat (tanpa filter kategori/terpopuler),
  /// dipakai untuk kartu "Tips Hari Ini" di halaman utama.
  static Future<ModulEdukasi?> getModulTerbaru() async {
    final data = await _client
        .from('modul_edukasi')
        .select()
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();

    return data != null ? ModulEdukasi.fromJson(data) : null;
  }

  /// Ambil daftar materi (langkah-langkah) di dalam satu modul, berurutan.
  static Future<List<MateriModul>> getMateri(String modulId) async {
    final data = await _client
        .from('materi_modul')
        .select()
        .eq('modul_id', modulId)
        .order('urutan', ascending: true);

    return (data as List)
        .map((e) => MateriModul.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // =========================================================
  // Fungsi ADMIN — tambah/ubah/hapus modul & materi
  // =========================================================

  static Future<void> tambahModul({
    required String judul,
    required String kategori,
    required String tingkat,
    required double rating,
    required bool terpopuler,
    String? deskripsi,
    String? gambarUrl,
  }) async {
    await _client.from('modul_edukasi').insert({
      'judul': judul,
      'kategori': kategori,
      'tingkat': tingkat,
      'rating': rating,
      'terpopuler': terpopuler,
      'deskripsi': deskripsi,
      'gambar_url': gambarUrl,
      'jumlah_materi': 0,
    });
  }

  static Future<void> updateModul(
      String id, {
        required String judul,
        required String kategori,
        required String tingkat,
        required double rating,
        required bool terpopuler,
        String? deskripsi,
        String? gambarUrl,
      }) async {
    await _client.from('modul_edukasi').update({
      'judul': judul,
      'kategori': kategori,
      'tingkat': tingkat,
      'rating': rating,
      'terpopuler': terpopuler,
      'deskripsi': deskripsi,
      'gambar_url': gambarUrl,
    }).eq('id', id);
  }

  static Future<void> hapusModul(String id) async {
    await _client.from('modul_edukasi').delete().eq('id', id);
  }

  static Future<void> tambahMateri({
    required String modulId,
    required int urutan,
    required String judul,
    required String konten,
  }) async {
    await _client.from('materi_modul').insert({
      'modul_id': modulId,
      'urutan': urutan,
      'judul': judul,
      'konten': konten,
    });
    await _perbaruiJumlahMateri(modulId);
  }

  static Future<void> updateMateri(
      String id, {
        required String judul,
        required String konten,
      }) async {
    await _client
        .from('materi_modul')
        .update({'judul': judul, 'konten': konten}).eq('id', id);
  }

  static Future<void> hapusMateri(String id, String modulId) async {
    await _client.from('materi_modul').delete().eq('id', id);
    await _perbaruiJumlahMateri(modulId);
  }

  static Future<void> _perbaruiJumlahMateri(String modulId) async {
    final res = await _client
        .from('materi_modul')
        .select()
        .eq('modul_id', modulId)
        .count(CountOption.exact);
    await _client
        .from('modul_edukasi')
        .update({'jumlah_materi': res.count}).eq('id', modulId);
  }
}
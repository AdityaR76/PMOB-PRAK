import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/diagnosis.dart';

class DiagnosisService {
  static final SupabaseClient _client = Supabase.instance.client;

  /// Ambil semua opsi gejala yang bisa dicentang user.
  static Future<List<Gejala>> getGejala() async {
    final data = await _client.from('gejala_master').select().order('gejala');

    return (data as List)
        .map((e) => Gejala.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Ambil semua data referensi hama/penyakit (dipakai untuk pencocokan).
  static Future<List<DiagnosisReferensi>> getDiagnosisReferensi() async {
    final data = await _client.from('diagnosis_referensi').select();

    return (data as List)
        .map((e) => DiagnosisReferensi.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Cocokkan gejala yang dicentang user dengan data referensi.
  /// Dipilih yang proporsi gejalanya paling banyak terpenuhi, dengan syarat
  /// minimal 50% gejala referensi tersebut ikut tercentang.
  /// Kalau tidak ada yang cocok, return null (dianggap kondisi sehat).
  static DiagnosisReferensi? cariKecocokan(
      List<DiagnosisReferensi> semuaDiagnosis,
      Set<String> gejalaTerpilihIds,
      ) {
    DiagnosisReferensi? terbaik;
    double skorTerbaik = 0;

    for (final d in semuaDiagnosis) {
      if (d.gejalaIds.isEmpty) continue;

      final jumlahCocok =
          d.gejalaIds.where(gejalaTerpilihIds.contains).length;
      if (jumlahCocok == 0) continue;

      final skor = jumlahCocok / d.gejalaIds.length;
      if (skor > skorTerbaik) {
        skorTerbaik = skor;
        terbaik = d;
      }
    }

    return (terbaik != null && skorTerbaik >= 0.5) ? terbaik : null;
  }

  /// Simpan hasil diagnosis ke riwayat milik user yang login.
  static Future<void> simpanRiwayat({
    required String tanaman,
    required List<String> gejalaTerpilihNama,
    required String namaMasalah,
    required String status,
    String? deskripsi,
    String? tindakan,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw Exception('Kamu harus login terlebih dahulu');
    }

    await _client.from('riwayat_diagnosis').insert({
      'user_id': userId,
      'tanaman': tanaman,
      'gejala_terpilih': gejalaTerpilihNama,
      'nama_masalah': namaMasalah,
      'deskripsi': deskripsi,
      'tindakan': tindakan,
      'status': status,
    });
  }

  /// Ambil riwayat diagnosis milik user yang login, terbaru duluan.
  /// [limit] & [offset] dipakai untuk pagination (misal 5 per halaman).
  static Future<List<RiwayatDiagnosis>> getRiwayat({
    int? limit,
    int offset = 0,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return [];

    var query = _client
        .from('riwayat_diagnosis')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false);

    final data = limit != null
        ? await query.range(offset, offset + limit - 1)
        : await query;

    return (data as List)
        .map((e) => RiwayatDiagnosis.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
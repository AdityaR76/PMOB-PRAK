import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/calendar_event.dart';

class CalendarService {
  static final SupabaseClient _client = Supabase.instance.client;

  /// Ambil semua event kalender tanam milik user, dalam satu bulan tertentu.
  static Future<List<CalendarEvent>> getEventsForMonth(
      int year,
      int month,
      ) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return [];

    final firstDay = DateTime(year, month, 1);
    final lastDay = DateTime(year, month + 1, 0);

    final data = await _client
        .from('jadwal_tanam')
        .select()
        .eq('user_id', userId)
        .gte('tanggal', _formatDate(firstDay))
        .lte('tanggal', _formatDate(lastDay))
        .order('tanggal', ascending: true);

    return (data as List)
        .map((e) => CalendarEvent.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Tambah event baru pada tanggal tertentu.
  static Future<void> addEvent({
    required DateTime tanggal,
    required String judul,
    required String jenis,
    String? jamMulai,
    String? jamSelesai,
    String? lokasi,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw Exception('Kamu harus login terlebih dahulu');
    }

    await _client.from('jadwal_tanam').insert({
      'user_id': userId,
      'tanggal': _formatDate(tanggal),
      'judul': judul,
      'jenis': jenis,
      'jam_mulai': jamMulai,
      'jam_selesai': jamSelesai,
      'lokasi': lokasi,
    });
  }

  /// Hapus satu event.
  static Future<void> deleteEvent(String id) async {
    await _client.from('jadwal_tanam').delete().eq('id', id);
  }

  static String _formatDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
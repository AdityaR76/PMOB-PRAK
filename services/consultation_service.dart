import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/expert.dart';
import '../models/chat_message.dart';

class ConsultationService {
  static final SupabaseClient _client = Supabase.instance.client;

  /// Ambil daftar konsultan (profiles dengan role = 'konsultan'),
  /// bisa difilter dengan pencarian nama.
  static Future<List<Consultant>> getConsultants({String? search}) async {
    var query = _client.from('profiles').select().eq('role', 'konsultan');

    if (search != null && search.trim().isNotEmpty) {
      query = query.ilike('nama', '%${search.trim()}%');
    }

    final data = await query.order('nama', ascending: true);

    return (data as List)
        .map((e) => Consultant.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Mulai konsultasi baru dengan konsultan tertentu, atau ambil id
  /// konsultasi yang sudah aktif kalau sebelumnya sudah pernah dimulai.
  /// Dipanggil saat user menekan tombol "Chat".
  static Future<String> startOrGetConsultation(String expertId) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw Exception('Kamu harus login terlebih dahulu');
    }

    // Cek apakah user ini sudah punya konsultasi aktif dengan konsultan ini
    final existing = await _client
        .from('consultations')
        .select('id')
        .eq('user_id', userId)
        .eq('expert_id', expertId)
        .eq('status', 'active')
        .maybeSingle();

    if (existing != null) {
      return existing['id'].toString();
    }

    // Belum ada -> buat baris konsultasi baru
    final inserted = await _client
        .from('consultations')
        .insert({
      'user_id': userId,
      'expert_id': expertId,
      'last_message': 'Konsultasi dimulai',
      'status': 'active',
    })
        .select('id')
        .single();

    return inserted['id'].toString();
  }

  /// Ambil role user yang sedang login ('petani' / 'konsultan' / dst)
  /// dari tabel profiles. Dipakai untuk menentukan tampilan halaman
  /// Konsultasi (petani vs konsultan).
  static Future<String?> getCurrentUserRole() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return null;

    final data = await _client
        .from('profiles')
        .select('role')
        .eq('id', userId)
        .maybeSingle();

    return data?['role']?.toString();
  }

  /// Ambil daftar konsultasi aktif milik user yang sedang login —
  /// berlaku baik dia login sebagai petani (user_id) maupun
  /// sebagai konsultan (expert_id). Nama & foto yang ditampilkan
  /// otomatis mengarah ke lawan bicaranya.
  static Future<List<ActiveConsultation>> getActiveConsultations() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return [];

    final data = await _client
        .from('consultations')
        .select(
      'id, last_message, user_id, expert_id, '
          'petani:profiles!user_id(nama, foto_profil), '
          'konsultan:profiles!expert_id(nama, foto_profil)',
    )
        .or('user_id.eq.$userId,expert_id.eq.$userId')
        .eq('status', 'active')
        .order('updated_at', ascending: false);

    return (data as List).map((row) {
      final akuPetani = row['user_id'].toString() == userId;
      // Kalau aku petani, lawan bicaraku adalah konsultan, begitu juga sebaliknya
      final lawanBicara = akuPetani
          ? (row['konsultan'] as Map<String, dynamic>? ?? {})
          : (row['petani'] as Map<String, dynamic>? ?? {});

      return ActiveConsultation.fromJson({
        'id': row['id'],
        'last_message': row['last_message'],
        'nama': lawanBicara['nama'],
        'foto_profil': lawanBicara['foto_profil'],
      });
    }).toList();
  }

  /// Ambil semua pesan pada satu konsultasi, diurutkan dari yang paling lama.
  static Future<List<ChatMessage>> getMessages(String consultationId) async {
    final data = await _client
        .from('messages')
        .select()
        .eq('consultation_id', consultationId)
        .order('created_at', ascending: true);

    return (data as List)
        .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<void> sendMessage(String consultationId, String text) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw Exception('Kamu harus login terlebih dahulu');
    }
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    await _client.from('messages').insert({
      'consultation_id': consultationId,
      'sender_id': userId,
      'message': trimmed,
    });

    await _client.from('consultations').update({
      'last_message': trimmed,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', consultationId);
  }

  /// Berlangganan pesan baru secara realtime pada satu konsultasi.
  /// Jangan lupa panggil `Supabase.instance.client.removeChannel(channel)`
  /// di `dispose()` halaman chat.
  static RealtimeChannel subscribeToMessages(
      String consultationId,
      void Function(ChatMessage message) onNewMessage,
      ) {
    final channel = _client
        .channel('messages:$consultationId')
        .onPostgresChanges(
      event: PostgresChangeEvent.insert,
      schema: 'public',
      table: 'messages',
      filter: PostgresChangeFilter(
        type: PostgresChangeFilterType.eq,
        column: 'consultation_id',
        value: consultationId,
      ),
      callback: (payload) {
        onNewMessage(ChatMessage.fromJson(payload.newRecord));
      },
    )
        .subscribe();

    return channel;
  }
}
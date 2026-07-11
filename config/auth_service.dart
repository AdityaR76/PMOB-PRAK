import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  static SupabaseClient get _supabase => Supabase.instance.client;

  static Map<String, dynamic>? _currentUser;

  static Map<String, dynamic>? get currentUser => _currentUser;

  static bool get isLoggedIn => _currentUser != null;

  static bool get isAdmin =>
      _currentUser?['role'] == 'admin';

  /// LOGIN
  static Future<String?> login(
      String email,
      String password,
      ) async {
    try {
      await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );

      final uid = _supabase.auth.currentUser!.id;

      final profile = await _supabase
          .from('profiles')
          .select()
          .eq('id', uid)
          .single();

      _currentUser = {
        'id': uid,
        'email': email,
        'name': profile['nama'],
        'role': profile['role'],
      };

      return null;
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return "Terjadi kesalahan: $e";
    }
  }

  /// REGISTER
  static Future<String?> register(
      String nama,
      String email,
      String password,
      ) async {
    try {
      final result = await _supabase.auth.signUp(
        email: email,
        password: password,
        data: {'nama': nama}, // dikirim ke trigger via raw_user_meta_data
      );

      if (result.user == null) {
        return "Registrasi gagal";
      }

      return null;
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return "Terjadi kesalahan: $e";
    }
  }

  /// LOGOUT
  static Future<void> logout() async {
    await _supabase.auth.signOut();
    _currentUser = null;
  }
}
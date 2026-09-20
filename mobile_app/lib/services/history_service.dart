import 'package:supabase_flutter/supabase_flutter.dart';

class HistoryService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<List<Map<String, dynamic>>> getScans() async {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      throw Exception("User not logged in");
    }

    final response = await _supabase
        .from('scan_history')
        .select()
        .eq('user_id', user.id)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(response);
  }

  Future<void> saveScan({
    required String content,
    required String verdict,
    required Map<String, dynamic> result,
  }) async {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      throw Exception("User not logged in");
    }
    await _supabase.from('scan_history').insert({
      'user_id': user.id,
      'content': content,
      'verdict': verdict,
      'result': result,
    });
  }
}

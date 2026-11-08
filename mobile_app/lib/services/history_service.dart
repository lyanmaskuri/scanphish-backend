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

  /// Deletes a single scan belonging to the current user.
  Future<void> deleteScan(dynamic id) async {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      throw Exception("User not logged in");
    }

    await _supabase
        .from('scan_history')
        .delete()
        .eq('id', id)
        .eq('user_id', user.id);
  }

  /// Saves a scan result to history.
  /// Silently skips if the user is not logged in — this must never
  /// throw and block the result screen from being shown.
  Future<void> saveScan({
    required String content,
    required String verdict,
    required Map<String, dynamic> result,
  }) async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;

    // 1. Save scan to private user history
    await _supabase.from('scan_history').insert({
      'user_id': user.id,
      'content': content,
      'verdict': verdict,
      'result': result,
    });

    // 2. Automatically broadcast detected phishing/suspicious URLs to public_links
    try {
      final rawUrls = result['urls_found'];
      if (rawUrls is! List || rawUrls.isEmpty) return;

      final metadata = user.userMetadata;
      final fullName = (metadata?['full_name'] as String?)?.trim();
      final submittedBy =
          (fullName != null && fullName.isNotEmpty) ? fullName : 'Anonymous';

      for (final rawItem in rawUrls) {
        if (rawItem is! Map) continue;
        final item = Map<String, dynamic>.from(rawItem);
        final url = item['url']?.toString().trim() ?? '';
        final itemVerdict = (item['verdict'] ??
                (item['is_phishing'] == true ? 'phishing' : 'legitimate'))
            .toString()
            .toLowerCase();

        // Only broadcast verified phishing or suspicious threats to the community
        if (url.isNotEmpty &&
            (itemVerdict == 'phishing' || itemVerdict == 'suspicious')) {
          final uri = Uri.tryParse(url);
          final domain = uri?.host.isNotEmpty == true ? uri!.host : null;
          final confidence = (item['confidence'] is num)
              ? (item['confidence'] as num).toDouble()
              : null;

          await _supabase.from('public_links').upsert({
            'url': url,
            'domain': domain,
            'verdict': itemVerdict,
            'confidence': confidence,
            'submitted_by': submittedBy,
          }, onConflict: 'url');
        }
      }
    } catch (_) {
      // Must never block the scan result screen if public broadcast fails
    }
  }
}

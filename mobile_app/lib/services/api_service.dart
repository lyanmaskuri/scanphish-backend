import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  // Hosted on Render.com free tier — cold starts can take up to 60 seconds.
  static const String baseUrl = "https://scanphish-fyp-2026.onrender.com";

  // Must match the SCANPHISH_API_KEY environment variable set on Render.
  static const String _apiKey = String.fromEnvironment(
    'SCANPHISH_API_KEY',
    defaultValue: '',
  );

  // 60s covers Render free-tier cold starts (typically 30–60s).
  static const Duration _requestTimeout = Duration(seconds: 60);

  /// Sends extracted text to the backend for phishing analysis.
  /// Throws an exception if the request fails.
  Future<Map<String, dynamic>> scanText(String text) async {
    try {
      final response = await http
          .post(
            Uri.parse("$baseUrl/scan"),
            headers: {
              "Content-Type": "application/json",
              if (_apiKey.isNotEmpty) "X-API-Key": _apiKey,
            },
            body: jsonEncode({"text": text}),
          )
          .timeout(_requestTimeout);

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else {
        throw Exception(
          "Server error (${response.statusCode}). Please try again.",
        );
      }
    } on Exception catch (e) {
      if (e.toString().contains('TimeoutException')) {
        throw Exception(
          "The server is warming up. Please wait a moment and try again.",
        );
      }
      rethrow;
    }
  }
}

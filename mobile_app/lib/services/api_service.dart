import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  //use render.com for hosting the backend, as it provides free hosting for small projects.
  static const String baseUrl = "https://scanphish-fyp-2026.onrender.com";

  /// Sends extracted text to the backend for phishing analysis.
  /// Throws an exception if the request fails.
  Future<Map<String, dynamic>> scanText(String text) async {
    final response = await http
        .post(
          Uri.parse("$baseUrl/scan"),
          headers: {"Content-Type": "application/json"},
          body: jsonEncode({"text": text}),
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception(
        "Server error (${response.statusCode}). Please try again.",
      );
    }
  }
}

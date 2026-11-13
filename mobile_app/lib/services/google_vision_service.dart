import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../config/vision_config.dart';
import 'ocr_service.dart';

class GoogleVisionService {
  GoogleVisionService._();
  static final GoogleVisionService instance = GoogleVisionService._();

  final OcrService _fallbackOcrService = OcrService();

  static const String _visionApiUrl =
      'https://vision.googleapis.com/v1/images:annotate';

  /// Extracts text from an image file using Google Cloud Vision API.
  /// Falls back to on-device ML Kit OCR if API key is not set or network fails.
  Future<String> extractText(String imagePath) async {
    final apiKey = VisionConfig.googleVisionApiKey.trim();

    // If no valid API key is set, fallback to on-device ML Kit immediately
    if (apiKey.isEmpty || apiKey == 'PASTE_YOUR_API_KEY_HERE') {
      return await _fallbackOcrService.extractText(imagePath);
    }

    try {
      final file = File(imagePath);
      if (!await file.exists()) {
        return '';
      }

      final imageBytes = await file.readAsBytes();
      final base64Image = base64Encode(imageBytes);

      final requestPayload = {
        'requests': [
          {
            'image': {
              'content': base64Image,
            },
            'features': [
              {
                'type': 'DOCUMENT_TEXT_DETECTION',
              },
            ],
          },
        ],
      };

      final response = await http
          .post(
            Uri.parse('$_visionApiUrl?key=$apiKey'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(requestPayload),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final responses = data['responses'] as List<dynamic>?;
        if (responses != null && responses.isNotEmpty) {
          final firstResponse = responses[0] as Map<String, dynamic>;

          // 1. Try fullTextAnnotation (rich structured document text)
          final fullText =
              firstResponse['fullTextAnnotation']?['text']?.toString();
          if (fullText != null && fullText.trim().isNotEmpty) {
            return fullText.trim();
          }

          // 2. Try textAnnotations fallback
          final textAnnotations =
              firstResponse['textAnnotations'] as List<dynamic>?;
          if (textAnnotations != null && textAnnotations.isNotEmpty) {
            final desc = textAnnotations[0]['description']?.toString();
            if (desc != null && desc.trim().isNotEmpty) {
              return desc.trim();
            }
          }
        }
      }

      // If Vision API returned error status, fallback to local ML Kit
      return await _fallbackOcrService.extractText(imagePath);
    } catch (_) {
      // In case of any network timeout or error, smoothly fallback to on-device OCR
      return await _fallbackOcrService.extractText(imagePath);
    }
  }

  void dispose() {
    _fallbackOcrService.dispose();
  }
}

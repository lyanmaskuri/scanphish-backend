import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OcrService {
  final TextRecognizer _textRecognizer = TextRecognizer(
    script: TextRecognitionScript.latin,
  );

  /// Extracts text from an image file path.
  /// Returns the extracted text, or an empty string if nothing was found.
  Future<String> extractText(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    final RecognizedText recognizedText = await _textRecognizer.processImage(
      inputImage,
    );
    return _normalizeSpacing(recognizedText.text);
  }

  /// Cleans up OCR spacing issues:
  /// - Collapses multiple blank lines into one
  /// - Removes trailing spaces from each line
  String _normalizeSpacing(String text) {
    return text
        .split('\n')
        .map((line) => line.trimRight())
        .join('\n')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }

  void dispose() {
    _textRecognizer.close();
  }
}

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
  /// - Collapses multiple spaces within a line into one
  /// - Removes leading/trailing spaces from each line
  /// - Joins non-empty consecutive lines into a single line (OCR line breaks)
  /// - Collapses multiple blank lines into one
  String _normalizeSpacing(String text) {
    final lines = text.split('\n').map((l) => l.trim().replaceAll(RegExp(r' {2,}'), ' ')).toList();

    final buffer = StringBuffer();
    String pending = '';

    for (final line in lines) {
      if (line.isEmpty) {
        if (pending.isNotEmpty) {
          buffer.writeln(pending);
          pending = '';
        }
        buffer.writeln();
      } else {
        pending = pending.isEmpty ? line : '$pending $line';
      }
    }
    if (pending.isNotEmpty) buffer.write(pending);

    return buffer.toString().replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
  }

  void dispose() {
    _textRecognizer.close();
  }
}

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OcrService {
  final TextRecognizer _textRecognizer = TextRecognizer(
    script: TextRecognitionScript.latin,
  );

  Future<String> extractText(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    final RecognizedText recognizedText = await _textRecognizer.processImage(
      inputImage,
    );
    return _normalizeSpacing(recognizedText.text);
  }

  String _normalizeSpacing(String text) {
    final lines =
        text
            .split('\n')
            .map((l) => l.trim().replaceAll(RegExp(r' {2,}'), ' '))
            .toList();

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

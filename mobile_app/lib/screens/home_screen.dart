import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

import '../services/ocr_service.dart';
import '../services/api_service.dart';
import '../services/history_service.dart';
import '../theme/app_theme.dart';
import 'result_screen.dart';
import 'history_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ImagePicker _picker = ImagePicker();
  final OcrService _ocrService = OcrService();
  final ApiService _apiService = ApiService();
  final HistoryService _historyService = HistoryService();

  bool _isProcessing = false;
  String? _errorMessage;

  @override
  void dispose() {
    _ocrService.dispose();
    super.dispose();
  }

  String _normalizeOcrUrls(String text) {
    final malformedScheme = RegExp(
      r'(https?)\s*:\s*[|Il!1]\s*/\s*/?',
      caseSensitive: false,
    );
    final spacedScheme = RegExp(
      r'(https?)\s*:\s*/\s*/?\s*',
      caseSensitive: false,
    );
    final urlFragmentBreak = RegExp(
      r'(https?://[^\s]+)\s+([A-Za-z0-9][A-Za-z0-9.-]*\.[A-Za-z]{2,}(?:/[^\s]*)?)',
      caseSensitive: false,
    );

    var normalized = text
        .replaceAllMapped(malformedScheme, (match) => '${match.group(1)}://')
        .replaceAllMapped(spacedScheme, (match) => '${match.group(1)}://');
    String? previous;
    while (normalized != previous) {
      previous = normalized;
      normalized = normalized.replaceAllMapped(
        urlFragmentBreak,
        (match) => '${match.group(1)}${match.group(2)}',
      );
    }
    return normalized;
  }

  Future<bool> _confirmCameraCapture() async {
    final shouldCapture = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Get a clearer scan'),
          content: const Text(
            'Use bright, even light. Hold the phone parallel to the message, avoid glare and shadows, and keep all text inside the frame.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Open camera'),
            ),
          ],
        );
      },
    );
    return shouldCapture ?? false;
  }

  Future<String?> _editExtractedText(String text) async {
    final controller = TextEditingController(text: text);
    final editedText = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Check extracted text'),
          content: TextField(
            controller: controller,
            autofocus: true,
            minLines: 6,
            maxLines: 12,
            keyboardType: TextInputType.multiline,
            decoration: const InputDecoration(
              hintText: 'Correct any OCR mistakes before scanning',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: const Text('Scan text'),
            ),
          ],
        );
      },
    );
    controller.dispose();
    return editedText;
  }

  Future<void> _pickImage(ImageSource source) async {
    setState(() => _errorMessage = null);

    try {
      if (source == ImageSource.camera && !await _confirmCameraCapture()) {
        return;
      }

      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        maxWidth: 2400,
        maxHeight: 2400,
        imageQuality: 95,
      );
      if (pickedFile == null) return;

      final CroppedFile? croppedFile = await ImageCropper().cropImage(
        sourcePath: pickedFile.path,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Crop image',
            toolbarColor: AppColors.primary,
            toolbarWidgetColor: Colors.white,
            initAspectRatio: CropAspectRatioPreset.original,
            lockAspectRatio: false,
          ),
          IOSUiSettings(title: 'Crop image'),
        ],
      );

      if (croppedFile == null) return;

      setState(() => _isProcessing = true);

      // Step 1: OCR - extract text from the image (on-device)
      final extractedText = _normalizeOcrUrls(
        await _ocrService.extractText(croppedFile.path),
      );

      if (extractedText.isEmpty) {
        setState(() {
          _isProcessing = false;
          _errorMessage =
              "No readable text found. Retake it in brighter, even light with the phone parallel to the message.";
        });
        return;
      }

      final confirmedText = await _editExtractedText(extractedText);
      if (confirmedText == null || confirmedText.isEmpty) {
        setState(() => _isProcessing = false);
        return;
      }

      // Step 2: Send extracted text to backend for phishing classification
      final result = await _apiService.scanText(confirmedText);

      //save the scan result to history
      await _historyService.saveScan(
        content: confirmedText,
        verdict: result['overall_verdict'] ?? 'unknown',
        result: result,
      );

      setState(() => _isProcessing = false);

      if (!mounted) return;

      // Step 3: Navigate to result screen
      Navigator.push(
        context,
        MaterialPageRoute(
          builder:
              (_) => ResultScreen(result: result, extractedText: confirmedText),
        ),
      );
    } catch (e) {
      setState(() {
        _isProcessing = false;
        _errorMessage = "Something went wrong: $e";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalPadding = screenWidth < 360 ? 14.0 : 20.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "ScanPhish",
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            12,
            horizontalPadding,
            20,
          ),
          child: _isProcessing ? _buildLoading() : _buildHomeContent(),
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return Center(
      child: Container(
        margin: const EdgeInsets.only(top: 120),
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.35)),
        ),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: AppColors.primaryBright),
            SizedBox(height: 18),
            Text(
              "Analyzing message",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 6),
            Text(
              "Checking text and links",
              style: TextStyle(color: Colors.white60),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHomeContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF12334B), Color(0xFF10243D)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.shield_rounded,
                    size: 24,
                    color: AppColors.primaryBright,
                  ),
                  SizedBox(width: 8),
                  Text(
                    "SCANPHISH",
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.6,
                      color: AppColors.primaryBright,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 18),
              Text(
                "Spot the warning\nbefore you tap.",
                style: TextStyle(
                  fontSize: 23,
                  height: 1.12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 8),
              Text(
                "Scan a message or screenshot for suspicious language and links.",
                style: TextStyle(color: Colors.white70, height: 1.3),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),

        const Text(
          'Start a scan',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),

        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => _pickImage(ImageSource.camera),
                icon: const Icon(Icons.camera_alt_rounded),
                label: const Text("Camera"),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _pickImage(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text("Gallery"),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 26),

        const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Recent Scans',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),

        const SizedBox(height: 8),

        InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const HistoryScreen()),
            );
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
            child: const Row(
              children: [
                Icon(Icons.history),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'View your scan history',
                    style: TextStyle(fontSize: 15),
                  ),
                ),
                Icon(Icons.arrow_forward_ios, size: 16),
              ],
            ),
          ),
        ),

        const SizedBox(height: 20),

        if (_errorMessage != null) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.danger.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.danger),
            ),
            child: Text(
              _errorMessage!,
              style: const TextStyle(color: Colors.white),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ],
    );
  }
}

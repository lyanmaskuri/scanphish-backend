import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

import '../services/ocr_service.dart';
import '../services/api_service.dart';
import '../services/history_service.dart';
import '../services/language_service.dart';
import '../services/sms_alert_service.dart';
import '../theme/app_theme.dart';
import 'extracted_text_screen.dart';
import 'result_screen.dart';
import 'history_screen.dart';
import 'menu_page.dart';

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
  void initState() {
    super.initState();
    SmsAlertService.instance.init(
      onThreatTapped: (message, url) {
        if (!mounted) return;
        _processMessageDirectly(message);
      },
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      SmsAlertService.instance.requestPermissions();
    });
  }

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
    // Comma misread as dot between alphanumeric characters inside a URL
    final commaAsDot = RegExp(r'(?<=[A-Za-z0-9]),(?=[A-Za-z0-9])');
    // Pipe misread as slash after the domain or inside path segments
    final pipeAsSlash = RegExp(r'\|');

    var normalized = text
        .replaceAllMapped(malformedScheme, (match) => '${match.group(1)}://')
        .replaceAllMapped(spacedScheme, (match) => '${match.group(1)}://')
        // Backslash misread as forward slash
        .replaceAll(r'\', '/')
        // Middle dot / bullet misread as dot
        .replaceAll('\u00b7', '.')
        .replaceAll('\u2022', '.');
    // Fix comma-as-dot and pipe-as-slash only inside URLs
    normalized = normalized.replaceAllMapped(
      RegExp(r'https?://[^\s]+', caseSensitive: false),
      (match) => match.group(0)!
          .replaceAllMapped(commaAsDot, (_) => '.')
          .replaceAllMapped(pipeAsSlash, (_) => '/'),
    );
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

  Future<void> _pickImage(ImageSource source) async {
    setState(() => _errorMessage = null);

    try {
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

      setState(() => _isProcessing = false);
      if (!mounted) return;

      final confirmedText = await Navigator.push<String>(
        context,
        MaterialPageRoute(
          builder: (_) => ExtractedTextScreen(extractedText: extractedText),
        ),
      );
      if (confirmedText == null || confirmedText.trim().isEmpty) return;

      setState(() => _isProcessing = true);

      // Send the user-confirmed text to the backend for phishing classification.
      final result = await _apiService.scanText(confirmedText.trim());

      //save the scan result to history
      await _historyService.saveScan(
        content: confirmedText.trim(),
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
              (_) => ResultScreen(
                result: result,
                extractedText: confirmedText.trim(),
              ),
        ),
      );
    } catch (e) {
      setState(() {
        _isProcessing = false;
        _errorMessage = "Something went wrong: $e";
      });
    }
  }

  Future<void> _processMessageDirectly(String text) async {
    if (text.trim().isEmpty) return;
    setState(() {
      _errorMessage = null;
      _isProcessing = true;
    });

    try {
      final result = await _apiService.scanText(text.trim());

      await _historyService.saveScan(
        content: text.trim(),
        verdict: result['overall_verdict'] ?? 'unknown',
        result: result,
      );

      setState(() => _isProcessing = false);

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ResultScreen(
            result: result,
            extractedText: text.trim(),
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _errorMessage = "Something went wrong: $e";
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalPadding = screenWidth < 360 ? 14.0 : 20.0;
    final lang = LanguageService.instance;

    return ValueListenableBuilder<bool>(
      valueListenable: lang.isBm,
      builder: (context, isBm, child) {
        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(
                Icons.menu_rounded,
                size: 28,
                color: AppColors.primary,
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MenuPage()),
                );
              },
            ),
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
              child: _isProcessing
                  ? _buildLoading(isBm)
                  : _buildHomeContent(isBm),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLoading(bool isBm) {
    return Center(
      child: Container(
        margin: const EdgeInsets.only(top: 120),
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.06),
              blurRadius: 16,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: AppColors.primaryBright),
            const SizedBox(height: 18),
            Text(
              isBm ? "Menganalisis mesej" : "Analyzing message",
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isBm
                  ? "Menyemak teks dan pautan\n(mungkin mengambil sedikit masa)"
                  : "Checking text and links\n(may take up to 60s on first scan)",
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHomeContent(bool isBm) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF193B70), Color(0xFF11264A)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.15),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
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
              const SizedBox(height: 16),
              Text(
                isBm
                    ? "Kesan amaran sebelum\nanda tekan pautan."
                    : "Spot the warning\nbefore you tap.",
                style: const TextStyle(
                  fontSize: 20,
                  height: 1.18,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isBm
                    ? "Imbas mesej atau tangkapan skrin untuk kesan bahasa dan pautan mencurigakan."
                    : "Scan a message or screenshot for suspicious language and links.",
                style: const TextStyle(color: Colors.white70, height: 1.3),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),

        Text(
          isBm ? 'Mula mengimbas' : 'Start a scan',
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),

        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => _pickImage(ImageSource.camera),
                icon: const Icon(Icons.camera_alt_rounded),
                label: Text(isBm ? "Kamera" : "Camera"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _pickImage(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined),
                label: Text(isBm ? "Galeri" : "Gallery"),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.border, width: 1.5),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 26),

        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            isBm ? 'Sejarah Imbasan' : 'Recent Scans',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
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
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                const Icon(Icons.history, color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isBm
                        ? 'Lihat sejarah imbasan anda'
                        : 'View your scan history',
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const Icon(Icons.arrow_forward_ios,
                    size: 16, color: AppColors.textSecondary),
              ],
            ),
          ),
        ),

        const SizedBox(height: 20),

        if (_errorMessage != null) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.danger.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.danger.withValues(alpha: 0.5),
              ),
            ),
            child: Text(
              _errorMessage!,
              style: const TextStyle(
                color: AppColors.danger,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ],
    );
  }
}

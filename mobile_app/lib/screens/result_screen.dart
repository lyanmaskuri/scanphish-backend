import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../services/history_service.dart';
import '../theme/app_theme.dart';
import '../widgets/detail_row.dart';

class ResultScreen extends StatefulWidget {
  final Map<String, dynamic> result;
  final String extractedText;

  const ResultScreen({
    super.key,
    required this.result,
    required this.extractedText,
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  late final TextEditingController _textController;
  late Map<String, dynamic> _result;
  bool _isEditingText = false;
  bool _isRescanning = false;
  String? _rescanError;

  final _apiService = ApiService();
  final _historyService = HistoryService();

  @override
  void initState() {
    super.initState();
    _result = widget.result;
    _textController = TextEditingController(text: widget.extractedText);
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _rescan() async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _isEditingText = false;
      _isRescanning = true;
      _rescanError = null;
    });

    try {
      final newResult = await _apiService.scanText(text);
      await _historyService.saveScan(
        content: text,
        verdict: newResult['overall_verdict'] ?? 'unknown',
        result: newResult,
      );
      if (!mounted) return;
      setState(() {
        _result = newResult;
        _isRescanning = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isRescanning = false;
        _rescanError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    final verdict = result['overall_verdict'] ?? 'unknown';
    final isPhishing = verdict == 'phishing';
    final isSuspicious = verdict == 'suspicious';
    final color =
        isPhishing
            ? AppColors.danger
            : isSuspicious
            ? AppColors.warning
            : AppColors.safe;
    final icon =
        isPhishing || isSuspicious
            ? Icons.warning_amber_rounded
            : Icons.check_circle_outline;
    final textAnalysis = result['text_analysis'] as Map<String, dynamic>?;
    final urlsFound = (result['urls_found'] as List?) ?? [];
    final uncertaintyWarning = result['uncertainty_warning']?.toString();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Scan Result',
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        color.withValues(alpha: 0.22),
                        AppColors.surface,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: color.withValues(alpha: 0.75)),
                  ),
                  child: Column(
                    children: [
                      Icon(icon, size: 44, color: color),
                      const SizedBox(height: 8),
                      Text(
                        isPhishing
                            ? 'PHISHING DETECTED'
                            : isSuspicious
                            ? 'SUSPICIOUS'
                            : 'LOOKS LEGITIMATE',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: color,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (uncertaintyWarning != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.warning.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Text(
                      uncertaintyWarning,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        height: 1.35,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                const Text(
                  'Automated screening can make mistakes. Do not enter passwords, OTPs, or payment details based only on this result.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white60,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 16),
                if (_rescanError != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.danger),
                    ),
                    child: Text(
                      _rescanError!,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Extracted Text',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white70,
                      ),
                    ),
                    if (_isRescanning)
                      const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primaryBright,
                          ),
                        ),
                      )
                    else if (_isEditingText)
                      // Confirm edit — triggers a fresh scan with corrected text
                      IconButton(
                        tooltip: 'Re-scan with edited text',
                        onPressed: _rescan,
                        icon: const Icon(Icons.check_rounded),
                      )
                    else
                      IconButton(
                        tooltip: 'Edit text',
                        onPressed: () => setState(() => _isEditingText = true),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                  ],
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.07),
                    ),
                  ),
                  child:
                      _isEditingText
                          ? TextField(
                            controller: _textController,
                            autofocus: true,
                            minLines: 4,
                            maxLines: 12,
                            keyboardType: TextInputType.multiline,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              height: 1.35,
                            ),
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              hintText: 'Edit extracted text',
                            ),
                          )
                          : Text(
                            _textController.text,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              height: 1.35,
                            ),
                          ),
                ),
                const SizedBox(height: 16),
                if (textAnalysis != null) ...[
                  DetailRow(
                    label: 'Message content analysis',
                    status:
                        textAnalysis['verdict'] == 'phishing'
                            ? 'Phishing'
                            : textAnalysis['verdict'] == 'suspicious'
                            ? 'Suspicious'
                            : 'Normal',
                    subtitle:
                        '${((textAnalysis['confidence'] ?? 0) * 100).toStringAsFixed(1)}% confidence',
                  ),
                  const SizedBox(height: 12),
                ],
                if (urlsFound.isNotEmpty) ...[
                  const Text(
                    'Links Found',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...urlsFound.map((u) {
                    final url = u['url'] ?? '';
                    final urlVerdict =
                        u['verdict'] ??
                        (u['is_phishing'] == true ? 'phishing' : 'legitimate');
                    final conf = ((u['confidence'] ?? 0) * 100).toStringAsFixed(
                      1,
                    );
                    final virustotal = u['virustotal'] as Map<String, dynamic>?;
                    final googleSafeBrowsing =
                        u['google_safe_browsing'] as Map<String, dynamic>?;
                    final externalSummaries = <String>[];
                    if (virustotal?['status'] == 'available') {
                      externalSummaries.add(
                        'VirusTotal: ${virustotal?['malicious'] ?? 0} malicious, ${virustotal?['suspicious'] ?? 0} suspicious',
                      );
                    } else if (virustotal?['status'] == 'not_found') {
                      externalSummaries.add('VirusTotal: No report found');
                    } else if (virustotal?['status'] == 'unavailable') {
                      externalSummaries.add('VirusTotal: Unavailable');
                    } else if (virustotal?['status'] == 'not_configured') {
                      externalSummaries.add('VirusTotal: Not configured');
                    }
                    if (googleSafeBrowsing?['status'] == 'available') {
                      externalSummaries.add(
                        googleSafeBrowsing?['is_threat'] == true
                            ? 'Google Safe Browsing: Threat detected'
                            : 'Google Safe Browsing: No known threat',
                      );
                    } else if (googleSafeBrowsing?['status'] ==
                        'not_configured') {
                      externalSummaries.add(
                        'Google Safe Browsing: Not configured',
                      );
                    } else if (googleSafeBrowsing?['status'] ==
                        'configuration_error') {
                      externalSummaries.add(
                        'Google Safe Browsing: Configuration error',
                      );
                    } else if (googleSafeBrowsing?['status'] == 'unavailable') {
                      externalSummaries.add(
                        'Google Safe Browsing: Unavailable',
                      );
                    }
                    final referenceChecks =
                        u['reference_checks'] as Map<String, dynamic>?;
                    final referenceNotes = <String>[];
                    if (referenceChecks?['shortened_url'] == true) {
                      referenceNotes.add('Shortened URL');
                    }
                    if (referenceChecks?['https'] == false) {
                      referenceNotes.add('No HTTPS');
                    }
                    final referenceSummary = referenceNotes.join(' | ');
                    return DetailRow(
                      label: url,
                      status:
                          urlVerdict == 'phishing'
                              ? 'Phishing'
                              : urlVerdict == 'suspicious'
                              ? 'Suspicious'
                              : 'Safe',
                      subtitle: [
                        '$conf% confidence',
                        ...externalSummaries,
                        if (referenceSummary.isNotEmpty) referenceSummary,
                      ].join('\n'),
                    );
                  }),
                ],
                const SizedBox(height: 32),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Scan Another Message'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

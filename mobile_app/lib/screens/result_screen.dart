import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/detail_row.dart';

class ResultScreen extends StatelessWidget {
  final Map<String, dynamic> result;
  final String? extractedText;

  const ResultScreen({
    super.key,
    required this.result,
    this.extractedText,
  });

  @override
  Widget build(BuildContext context) {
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
    // True when the text has anything besides links (letters/digits).
    final hasMessageText = (extractedText == null || extractedText!.isEmpty)
        ? (textAnalysis != null)
        : extractedText!
            .replaceAll(RegExp(r'https?://\S+', caseSensitive: false), '')
            .contains(RegExp(r'[A-Za-z0-9]'));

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
                        color: AppColors.warning,
                        fontWeight: FontWeight.w600,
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
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 20),
                if (textAnalysis != null && hasMessageText) ...[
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
                      color: AppColors.textPrimary,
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

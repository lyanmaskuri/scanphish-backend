import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/detail_row.dart';
import '../widgets/verdict_illustration.dart';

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

    final Color statusColor = isPhishing
        ? AppColors.danger
        : isSuspicious
            ? AppColors.warning
            : AppColors.safe;

    final String verdictTitle = isPhishing
        ? 'PHISHING DETECTED'
        : isSuspicious
            ? 'SUSPICIOUS CONTENT'
            : 'LOOKS LEGITIMATE';

    final String verdictSubtitle = isPhishing
        ? 'Dangerous. This message or link shows strong indicators of an online scam aiming to steal your money, account, or personal info.'
        : isSuspicious
            ? 'Caution advised. This message contains unusual characteristics or unverified links.'
            : 'All clear. No common scam or phishing indicators were detected in this message.';

    final textAnalysis = result['text_analysis'] as Map<String, dynamic>?;
    final urlsFound = (result['urls_found'] as List?) ?? [];
    final uncertaintyWarning = result['uncertainty_warning']?.toString();

    // Check if message has text beyond links
    final hasMessageText = (extractedText == null || extractedText!.isEmpty)
        ? (textAnalysis != null)
        : extractedText!
            .replaceAll(RegExp(r'https?://\S+', caseSensitive: false), '')
            .contains(RegExp(r'[A-Za-z0-9]'));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Scan Result',
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.3),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top Verdict Card with Animated Phishing Illustration
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: statusColor.withValues(alpha: 0.35),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: statusColor.withValues(alpha: 0.06),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Dynamic Custom Graphic / Animation
                    VerdictIllustration(
                      verdict: verdict,
                      size: 96,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      verdictTitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: statusColor,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      verdictSubtitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textPrimary,
                        height: 1.45,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

              if (uncertaintyWarning != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.warning.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(
                    uncertaintyWarning,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.warning,
                      fontWeight: FontWeight.w600,
                      fontSize: 12.5,
                      height: 1.35,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 22),

              // Message Content Analysis Section
              if (textAnalysis != null && hasMessageText) ...[
                const Text(
                  'Message Content Check',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 8),
                DetailRow(
                  label: 'Message wording analysis',
                  status: textAnalysis['verdict'] == 'phishing'
                      ? 'Phishing'
                      : textAnalysis['verdict'] == 'suspicious'
                          ? 'Suspicious'
                          : 'Normal',
                  subtitle:
                      '${((textAnalysis['confidence'] ?? 0) * 100).toStringAsFixed(1)}% confidence',
                ),
                const SizedBox(height: 16),
              ],

              // Links Section
              if (urlsFound.isNotEmpty) ...[
                Text(
                  'Links Checked (${urlsFound.length})',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 8),
                ...urlsFound.map((u) {
                  final url = u['url'] ?? '';
                  final urlVerdict = u['verdict'] ??
                      (u['is_phishing'] == true ? 'phishing' : 'legitimate');
                  final conf =
                      ((u['confidence'] ?? 0) * 100).toStringAsFixed(1);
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
                  final status = urlVerdict == 'phishing'
                      ? 'Phishing'
                      : urlVerdict == 'suspicious'
                          ? 'Suspicious'
                          : 'Safe';

                  return DetailRow(
                    label: url,
                    status: status,
                    subtitle: [
                      '$conf% confidence',
                      if (referenceSummary.isNotEmpty) referenceSummary,
                    ].join('\n'),
                  );
                }),
              ],

              const SizedBox(height: 28),

              // Bottom Button
              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.refresh_rounded, size: 20),
                  label: const Text(
                    'Scan Another Message',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

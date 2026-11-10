import 'package:flutter/material.dart';
import '../services/language_service.dart';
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

    final textAnalysis = result['text_analysis'] as Map<String, dynamic>?;
    final urlsFound = (result['urls_found'] as List?) ?? [];
    final uncertaintyWarning = result['uncertainty_warning']?.toString();

    // Check if message has text beyond links
    final hasMessageText = (extractedText == null || extractedText!.isEmpty)
        ? (textAnalysis != null)
        : extractedText!
            .replaceAll(RegExp(r'https?://\S+', caseSensitive: false), '')
            .contains(RegExp(r'[A-Za-z0-9]'));

    final lang = LanguageService.instance;

    return ValueListenableBuilder<bool>(
      valueListenable: lang.isBm,
      builder: (context, isBm, child) {
        final String verdictTitle = isPhishing
            ? (isBm ? 'PANCINGAN DATA DIKESAN' : 'PHISHING DETECTED')
            : isSuspicious
                ? (isBm ? 'KANDUNGAN MENCURIGAKAN' : 'SUSPICIOUS CONTENT')
                : (isBm ? 'KANDUNGAN SAHIH' : 'LOOKS LEGITIMATE');

        final String verdictSubtitle = isPhishing
            ? (isBm
                ? 'Bahaya. Mesej atau pautan ini menunjukkan tanda penipuan untuk mencuri wang, akaun, atau maklumat peribadi anda.'
                : 'Dangerous. This message or link shows strong indicators of an online scam aiming to steal your money, account, or personal info.')
            : isSuspicious
                ? (isBm
                    ? 'Perhatian diperlukan. Mesej ini mengandungi ciri luar biasa atau pautan yang tidak disahkan.'
                    : 'Caution advised. This message contains unusual characteristics or unverified links.')
                : (isBm
                    ? 'Selamat. Tiada tanda pancingan data atau penipuan dikesan dalam mesej ini.'
                    : 'All clear. No common scam or phishing indicators were detected in this message.');

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: Text(
              isBm ? 'Keputusan Imbasan' : 'Scan Result',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                letterSpacing: 0.3,
              ),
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
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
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
                          size: 92,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          verdictTitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: isBm ? 16.5 : 17.5,
                            fontWeight: FontWeight.w800,
                            color: statusColor,
                            letterSpacing: 0.4,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          verdictSubtitle,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textPrimary,
                            height: 1.4,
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
                          fontSize: 12,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 20),

                  // Message Content Analysis Section
                  if (textAnalysis != null && hasMessageText) ...[
                    Text(
                      isBm ? 'Semakan Kandungan Mesej' : 'Message Content Check',
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DetailRow(
                      label: isBm ? 'Analisis ayat mesej' : 'Message wording analysis',
                      status: textAnalysis['verdict'] == 'phishing'
                          ? (isBm ? 'Pancingan Data' : 'Phishing')
                          : textAnalysis['verdict'] == 'suspicious'
                              ? (isBm ? 'Mencurigakan' : 'Suspicious')
                              : (isBm ? 'Biasa' : 'Normal'),
                      subtitle:
                          '${((textAnalysis['confidence'] ?? 0) * 100).toStringAsFixed(1)}% ${isBm ? 'keyakinan' : 'confidence'}',
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Links Section
                  if (urlsFound.isNotEmpty) ...[
                    Text(
                      isBm
                          ? 'Pautan Disemak (${urlsFound.length})'
                          : 'Links Checked (${urlsFound.length})',
                      style: const TextStyle(
                        fontSize: 14.5,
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
                        referenceNotes.add(isBm ? 'Pautan Dipendekkan' : 'Shortened URL');
                      }
                      if (referenceChecks?['https'] == false) {
                        referenceNotes.add(isBm ? 'Tiada HTTPS' : 'No HTTPS');
                      }
                      final referenceSummary = referenceNotes.join(' | ');
                      final status = urlVerdict == 'phishing'
                          ? (isBm ? 'Pancingan Data' : 'Phishing')
                          : urlVerdict == 'suspicious'
                              ? (isBm ? 'Mencurigakan' : 'Suspicious')
                              : (isBm ? 'Selamat' : 'Safe');

                      return DetailRow(
                        label: url,
                        status: status,
                        subtitle: [
                          '$conf% ${isBm ? 'keyakinan' : 'confidence'}',
                          if (referenceSummary.isNotEmpty) referenceSummary,
                        ].join('\n'),
                      );
                    }),
                  ],

                  const SizedBox(height: 26),

                  // Bottom Button
                  SizedBox(
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.refresh_rounded, size: 19),
                      label: Text(
                        isBm ? 'Imbas Mesej Lain' : 'Scan Another Message',
                        style: const TextStyle(
                          fontSize: 14.5,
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
      },
    );
  }
}

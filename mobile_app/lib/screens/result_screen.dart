import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_theme.dart';
import '../widgets/detail_row.dart';

class ResultScreen extends StatelessWidget {
  final Map<String, dynamic> result;
  final String? extractedText;

  const ResultScreen({super.key, required this.result, this.extractedText});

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

    final emoji = isPhishing ? '🚨' : isSuspicious ? '⚠️' : '🛡️';
    final verdictTitle = isPhishing
        ? 'PHISHING SCAM DETECTED'
        : isSuspicious
        ? 'SUSPICIOUS CONTENT'
        : 'LOOKS CLEAN & LEGITIMATE';
    final verdictSubtitle = isPhishing
        ? 'Dangerous! This message is attempting to steal your personal info, account, or money.'
        : isSuspicious
        ? 'Be cautious! This message looks unusual or unverified.'
        : 'All clear! No common scam or phishing patterns detected.';

    final textAnalysis = result['text_analysis'] as Map<String, dynamic>?;
    final urlsFound = (result['urls_found'] as List?) ?? [];
    final uncertaintyWarning = result['uncertainty_warning']?.toString();
    // True when the text has anything besides links (letters/digits).
    final hasMessageText =
        (extractedText == null || extractedText!.isEmpty)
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
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top Verdict Hero Card (Age-friendly with sticker emoji)
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        color.withValues(alpha: 0.18),
                        AppColors.surface,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: color.withValues(alpha: 0.65),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: color.withValues(alpha: 0.08),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: color.withValues(alpha: 0.35),
                            width: 2,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          emoji,
                          style: const TextStyle(fontSize: 22),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        verdictTitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: color,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        verdictSubtitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textPrimary,
                          height: 1.3,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),

                if (uncertaintyWarning != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.warning.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('⚠️', style: TextStyle(fontSize: 16)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            uncertaintyWarning,
                            style: const TextStyle(
                              color: AppColors.warning,
                              fontWeight: FontWeight.w600,
                              fontSize: 12.5,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 20),

                // Message Text Analysis Section
                if (textAnalysis != null && hasMessageText) ...[
                  const Row(
                    children: [
                      Text(
                        'Message Content Check',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  DetailRow(
                    label: 'Message wording analysis',
                    status:
                        textAnalysis['verdict'] == 'phishing'
                            ? 'Phishing'
                            : textAnalysis['verdict'] == 'suspicious'
                            ? 'Suspicious'
                            : 'Normal',
                    subtitle:
                        '${((textAnalysis['confidence'] ?? 0) * 100).toStringAsFixed(1)}% confidence',
                  ),
                  const SizedBox(height: 14),
                ],

                // Links Section
                if (urlsFound.isNotEmpty) ...[
                  Row(
                    children: [
                      Text(
                        'Links Checked (${urlsFound.length})',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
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
                    final status =
                        urlVerdict == 'phishing'
                            ? 'Phishing'
                            : urlVerdict == 'suspicious'
                            ? 'Suspicious'
                            : 'Safe';

                    return DetailRow(
                      label: url,
                      status: status,
                      isLink: true,
                      subtitle: [
                        '$conf% confidence',
                        if (referenceSummary.isNotEmpty) referenceSummary,
                      ].join('\n'),
                      onTap:
                          () =>
                              _handleUrlTap(context, url: url, status: status),
                    );
                  }),
                ],

                const SizedBox(height: 28),

                ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.refresh_rounded, size: 20),
                  label: const Text(
                    'Scan Another Message',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _handleUrlTap(
    BuildContext context, {
    required String url,
    required String status,
  }) async {
    final isPhishing = status == 'Phishing';
    final isSuspicious = status == 'Suspicious';

    if (isPhishing || isSuspicious) return;
    {
      // Safe link: ask for explicit user confirmation before opening
      final shouldOpen = await showDialog<bool>(
        context: context,
        builder:
            (ctx) => AlertDialog(
              scrollable: true,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              backgroundColor: AppColors.surface,
              titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 12,
              ),
              actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              title: const Row(
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    color: AppColors.safe,
                    size: 26,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '🌐 Open Website?',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'This link appears safe and clean. Would you like to view it in your browser?',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textPrimary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      url,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton.icon(
                  onPressed: () => Navigator.pop(ctx, true),
                  icon: const Icon(Icons.open_in_browser_rounded, size: 16),
                  label: const Text('Open in Browser'),
                ),
              ],
            ),
      );

      if (shouldOpen == true) {
        final uri = Uri.tryParse(url.startsWith('http') ? url : 'https://$url');
        if (uri != null) {
          try {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          } catch (_) {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Could not open browser for this URL.'),
                ),
              );
            }
          }
        }
      }
    }
  }
}
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/detail_row.dart';

class ResultScreen extends StatelessWidget {
  final Map<String, dynamic> result;
  final String extractedText;

  const ResultScreen({
    super.key,
    required this.result,
    required this.extractedText,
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

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Scan Result",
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
                            ? "PHISHING DETECTED"
                            : isSuspicious
                            ? "SUSPICIOUS"
                            : "LOOKS LEGITIMATE",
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

                const Text(
                  "Automated screening can make mistakes. Do not enter passwords, OTPs, or payment details based only on this result.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white60,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 16),

                const Text(
                  "Extracted Text",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 8),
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
                  child: Text(
                    extractedText,
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
                const SizedBox(height: 16),

                if (textAnalysis != null) ...[
                  DetailRow(
                    label: "Message content analysis",
                    status:
                        textAnalysis['verdict'] == 'phishing'
                            ? "Phishing"
                            : textAnalysis['verdict'] == 'suspicious'
                            ? "Suspicious"
                            : "Normal",
                    subtitle:
                        "${((textAnalysis['confidence'] ?? 0) * 100).toStringAsFixed(1)}% confidence",
                  ),
                  const SizedBox(height: 12),
                ],

                if (urlsFound.isNotEmpty) ...[
                  const Text(
                    "Links Found",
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
                    final virustotalAvailable =
                        virustotal?['status'] == 'available';
                    final virustotalSummary =
                        virustotalAvailable
                            ? "VirusTotal: ${virustotal?['malicious'] ?? 0} malicious, ${virustotal?['suspicious'] ?? 0} suspicious"
                            : null;
                    return DetailRow(
                      label: url,
                      status:
                          urlVerdict == 'phishing'
                              ? "Phishing"
                              : urlVerdict == 'suspicious'
                              ? "Suspicious"
                              : "Safe",
                      subtitle:
                          virustotalSummary == null
                              ? "$conf% confidence"
                              : "$conf% confidence\n$virustotalSummary",
                    );
                  }),
                ],

                const SizedBox(height: 32),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text("Scan Another Message"),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

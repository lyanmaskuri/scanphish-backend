import 'package:flutter/material.dart';
import '../services/history_service.dart';
import '../services/language_service.dart';
import '../theme/app_theme.dart';
import 'result_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final HistoryService _historyService = HistoryService();
  late Future<List<Map<String, dynamic>>> _scans;
  final Set<dynamic> _deletedIds = {};

  @override
  void initState() {
    super.initState();
    _scans = _historyService.getScans();
  }

  void _reload() {
    setState(() {
      _deletedIds.clear();
      _scans = _historyService.getScans();
    });
  }

  Future<void> _deleteScan(dynamic id, bool isBm) async {
    setState(() => _deletedIds.add(id));
    try {
      await _historyService.deleteScan(id);
    } catch (_) {
      if (!mounted) return;
      setState(() => _deletedIds.remove(id));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isBm
                ? 'Gagal memadam imbasan. Sila cuba lagi.'
                : 'Could not delete scan. Try again.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = LanguageService.instance;

    return ValueListenableBuilder<bool>(
      valueListenable: lang.isBm,
      builder: (context, isBm, child) {
        return Scaffold(
          appBar: AppBar(
            title: Text(
              isBm ? 'Sejarah Imbasan' : 'History',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          body: FutureBuilder<List<Map<String, dynamic>>>(
            future: _scans,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          isBm
                              ? 'Gagal memuatkan sejarah imbasan.'
                              : 'Could not load scan history.',
                          style: const TextStyle(fontSize: 13.5),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _reload,
                          icon: const Icon(Icons.refresh, size: 18),
                          label: Text(
                            isBm ? 'Cuba Lagi' : 'Retry',
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final scans =
                  (snapshot.data ?? [])
                      .where((s) => !_deletedIds.contains(s['id']))
                      .toList();
              if (scans.isEmpty) {
                return Center(
                  child: Text(
                    isBm
                        ? 'Tiada sejarah imbasan lagi.'
                        : 'No scan history yet.',
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: () async {
                  _reload();
                  await _scans;
                },
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  itemCount: scans.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final scan = scans[index];
                    final verdict = scan['verdict']?.toString() ?? 'unknown';
                    final isPhishing = verdict.toLowerCase() == 'phishing';
                    final content = scan['content']?.toString() ?? '';
                    final createdAt = scan['created_at']?.toString();

                    final isSuspicious = verdict.toLowerCase() == 'suspicious';
                    final tagColor =
                        isPhishing
                            ? AppColors.danger
                            : isSuspicious
                            ? AppColors.warning
                            : AppColors.safe;
                    final tagText =
                        isPhishing
                            ? (isBm ? 'Pancingan' : 'Phishing')
                            : isSuspicious
                            ? (isBm ? 'Mencurigakan' : 'Suspicious')
                            : (isBm ? 'Sahih' : 'Legitimate');
                    final urlMatches =
                        RegExp(
                          r'(https?://\S+|www\.\S+)',
                          caseSensitive: false,
                        ).allMatches(content).map((m) => m.group(0)!).toList();
                    final linkText =
                        urlMatches.isNotEmpty
                            ? urlMatches.first +
                                (urlMatches.length > 1
                                    ? '  (+${urlMatches.length - 1})'
                                    : '')
                            : (isBm ? 'Tiada pautan dikesan' : 'No link found');

                    final tile = Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          final rawResult = scan['result'];
                          final Map<String, dynamic> resultMap = (rawResult is Map)
                              ? Map<String, dynamic>.from(rawResult)
                              : {
                                  'overall_verdict': verdict.toLowerCase(),
                                  'urls_found': urlMatches
                                      .map((u) => {
                                            'url': u,
                                            'verdict': verdict.toLowerCase(),
                                            'is_phishing': isPhishing,
                                            'is_suspicious': isSuspicious,
                                          })
                                      .toList(),
                                };

                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ResultScreen(
                                result: resultMap,
                                extractedText: content,
                              ),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      linkText,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: tagColor.withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: tagColor.withValues(alpha: 0.3),
                                      ),
                                    ),
                                    child: Text(
                                      tagText,
                                      style: TextStyle(
                                        color: tagColor,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 10.5,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.chevron_right_rounded,
                                    size: 18,
                                    color: AppColors.textSecondary,
                                  ),
                                ],
                              ),
                              if (createdAt != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  createdAt.length >= 10
                                      ? createdAt.substring(0, 10)
                                      : createdAt,
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                    final id = scan['id'];
                    if (id == null) return tile;

                    return Dismissible(
                      key: ValueKey(id),
                      direction: DismissDirection.endToStart,
                      onDismissed: (_) => _deleteScan(id, isBm),
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        decoration: BoxDecoration(
                          color: Colors.redAccent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      child: tile,
                    );
                  },
                ),
              );
            },
          ),
        );
      },
    );
  }
}

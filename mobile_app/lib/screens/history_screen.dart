import 'package:flutter/material.dart';
import '../services/history_service.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final HistoryService _historyService = HistoryService();
  late Future<List<Map<String, dynamic>>> _scans;

  @override
  void initState() {
    super.initState();
    _scans = _historyService.getScans();
  }

  void _reload() {
    setState(() => _scans = _historyService.getScans());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'History',
          style: TextStyle(fontWeight: FontWeight.bold),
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
                    const Text('Could not load scan history.'),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _reload,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          final scans = snapshot.data ?? [];
          if (scans.isEmpty) {
            return const Center(
              child: Text(
                'No scan history yet.',
                style: TextStyle(fontSize: 14, color: Colors.white70),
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

                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                  visualDensity: VisualDensity.compact,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  tileColor: Colors.white.withValues(alpha: 0.06),
                  leading: Icon(
                    isPhishing
                        ? Icons.warning_amber_rounded
                        : Icons.check_circle_outline,
                    color: isPhishing ? Colors.redAccent : Colors.greenAccent,
                  ),
                  title: Text(
                    verdict.toUpperCase(),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    content,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing:
                      createdAt == null
                          ? null
                          : Text(
                            createdAt.length >= 10
                                ? createdAt.substring(0, 10)
                                : createdAt,
                            style: const TextStyle(color: Colors.white60),
                          ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

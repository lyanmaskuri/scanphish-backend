import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class MenuPage extends StatelessWidget {
  final bool isBm;

  const MenuPage({super.key, this.isBm = false});

  void _showHowToUse(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              isBm ? 'Cara Penggunaan' : 'How To Use',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 16),
            _buildStep(
              number: '1',
              title: isBm ? 'Tangkap atau Pilih Gambar' : 'Snap or Pick Image',
              desc: isBm
                  ? 'Gunakan kamera atau galeri untuk memilih tangkapan skrin SMS/mesej yang mencurigakan.'
                  : 'Use camera or gallery to select a suspicious SMS or message screenshot.',
            ),
            _buildStep(
              number: '2',
              title: isBm ? 'Semak Teks OCR' : 'Review Extracted Text',
              desc: isBm
                  ? 'Periksa teks yang diekstrak daripada gambar dan betulkan sebarang ralat jika perlu.'
                  : 'Verify the extracted text from the image and correct any OCR errors if needed.',
            ),
            _buildStep(
              number: '3',
              title: isBm ? 'Dapatkan Keputusan Segera' : 'Get Instant Analysis',
              desc: isBm
                  ? 'Model pintar AI ScanPhish akan mengimbas kata kunci dan pautan untuk mengesan tanda-tanda penipuan.'
                  : 'ScanPhish AI model will evaluate message wording and links for scam indicators.',
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  isBm ? 'Faham' : 'Got it',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _buildStep({
    required String number,
    required String title,
    required String desc,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.surfaceRaised,
              shape: BoxShape.circle,
            ),
            child: Text(
              number,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  desc,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showAbout(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        backgroundColor: AppColors.surface,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.surfaceRaised,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.shield_rounded,
                color: AppColors.primary,
                size: 24,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              isBm ? 'Tentang ScanPhish' : 'About ScanPhish',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isBm
                  ? 'ScanPhish ialah aplikasi pintar berasaskan Machine Learning yang direka untuk mengesan dan melindungi pengguna daripada ancaman pancingan data (phishing) dan SMS scam.'
                  : 'ScanPhish is an intelligent Machine Learning-powered application designed to detect and protect users from phishing threats and scam messages.',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textPrimary,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isBm ? 'Versi Aplikasi' : 'App Version',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const Text(
                    '1.0.0 (FYP 2026)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(isBm ? 'Tutup' : 'Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Close button 'X' at top
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: () => Navigator.pop(context),
                icon: const Icon(
                  Icons.close_rounded,
                  size: 30,
                  color: AppColors.primary,
                ),
              ),

              const SizedBox(height: 36),

              // Menu items list with dividers (MyDigital ID style)
              _buildMenuItem(
                title: isBm ? 'Utama' : 'Home',
                onTap: () => Navigator.pop(context),
              ),
              const Divider(color: AppColors.border, height: 1),

              _buildMenuItem(
                title: isBm ? 'Cara Penggunaan' : 'How To Use',
                onTap: () => _showHowToUse(context),
              ),
              const Divider(color: AppColors.border, height: 1),

              _buildMenuItem(
                title: isBm ? 'Tentang ScanPhish' : 'About',
                onTap: () => _showAbout(context),
              ),
              const Divider(color: AppColors.border, height: 1),

              const Spacer(),

              // Bottom watermark
              Center(
                child: Text(
                  'ScanPhish v1.0.0',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary.withValues(alpha: 0.7),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuItem({
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: AppColors.primary,
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }
}


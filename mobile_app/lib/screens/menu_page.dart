import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/language_service.dart';
import '../services/sms_alert_service.dart';
import '../theme/app_theme.dart';
import 'welcome_page.dart';

class MenuPage extends StatelessWidget {
  const MenuPage({super.key});

  Future<void> _confirmLogout(BuildContext context, bool isBm) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.logout_rounded, color: AppColors.danger, size: 24),
            const SizedBox(width: 10),
            Text(
              isBm ? 'Log Keluar' : 'Logout',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        content: Text(
          isBm
              ? 'Adakah anda pasti mahu log keluar daripada akaun anda?'
              : 'Are you sure you want to log out of your account?',
          style: const TextStyle(
            fontSize: 13.5,
            color: AppColors.textSecondary,
            height: 1.4,
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              isBm ? 'Batal' : 'Cancel',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            ),
            child: Text(
              isBm ? 'Log Keluar' : 'Logout',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      try {
        await Supabase.instance.client.auth.signOut();
      } catch (_) {}
      if (!context.mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const WelcomePage()),
        (route) => false,
      );
    }
  }

  Future<void> _openDashboard(BuildContext context) async {
    final uri = Uri.parse('https://scanphish-dashboard.vercel.app/');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open web dashboard.')),
      );
    }
  }

  void _showHowToUse(BuildContext context, bool isBm) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SingleChildScrollView(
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
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 16),
            _buildStep(
              number: '1',
              title: isBm ? 'Tangkap atau Pilih Gambar' : 'Snap or Pick Image',
              desc: isBm
                  ? 'Gunakan kamera atau galeri untuk memilih tangkapan skrin SMS yang mencurigakan.'
                  : 'Use camera or gallery to select a suspicious SMS or message screenshot.',
            ),
            _buildStep(
              number: '2',
              title: isBm ? 'Semak Teks Imbasan' : 'Review Extracted Text',
              desc: isBm
                  ? 'Periksa teks yang dikesan daripada gambar dan betulkan jika ada ralat.'
                  : 'Verify the extracted text from the image and correct any OCR errors if needed.',
            ),
            _buildStep(
              number: '3',
              title: isBm ? 'Dapatkan Keputusan Segera' : 'Get Instant Analysis',
              desc: isBm
                  ? 'Model pintar AI ScanPhish akan mengimbas kata kunci dan pautan untuk mengesan tanda scam.'
                  : 'ScanPhish AI model will evaluate message wording and links for scam indicators.',
            ),
            _buildStep(
              number: '4',
              title: isBm ? 'Pantau di Web Dashboard' : 'Monitor on Web Dashboard',
              desc: isBm
                  ? 'Anda boleh melawat Papan Pemuka Web untuk memantau ancaman terkini dan senarai pautan scam yang dikesan komuniti secara masa nyata.'
                  : 'Visit the Web Dashboard to view real-time threat stats and verified scam links detected across the community.',
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 46,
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
            width: 26,
            height: 26,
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
                fontSize: 12,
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
                    fontSize: 13.5,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  desc,
                  style: const TextStyle(
                    fontSize: 12,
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

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: LanguageService.instance.isBm,
      builder: (context, isBm, child) {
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
                      size: 28,
                      color: AppColors.primary,
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Menu items list with dividers
                  _buildMenuItem(
                    title: isBm ? 'Utama' : 'Home',
                    onTap: () => Navigator.pop(context),
                  ),
                  const Divider(color: AppColors.border, height: 1),

                  _buildMenuItem(
                    title: isBm ? 'Cara Penggunaan' : 'How To Use',
                    onTap: () => _showHowToUse(context, isBm),
                  ),
                  const Divider(color: AppColors.border, height: 1),

                  _buildMenuItem(
                    title: isBm ? 'Papan Pemuka Web' : 'Web Dashboard',
                    trailing: const Icon(
                      Icons.open_in_new_rounded,
                      size: 19,
                      color: AppColors.primary,
                    ),
                    onTap: () => _openDashboard(context),
                  ),
                  const Divider(color: AppColors.border, height: 1),

                  _buildMenuItem(
                    title: isBm ? 'Uji Amaran SMS Masuk' : 'Test Real-Time Alert',
                    trailing: const Icon(
                      Icons.notification_important_rounded,
                      size: 20,
                      color: AppColors.danger,
                    ),
                    onTap: () async {
                      Navigator.pop(context);
                      await SmsAlertService.instance.simulateAlert();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              isBm
                                  ? 'Amaran ancaman dihantar! Sila tarik talam notifikasi telefon anda.'
                                  : 'Threat alert sent! Check your phone notification tray.',
                            ),
                            backgroundColor: AppColors.danger,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    },
                  ),
                  const Divider(color: AppColors.border, height: 1),

                  _buildMenuItem(
                    title: isBm ? 'Log Keluar' : 'Logout',
                    textColor: AppColors.danger,
                    onTap: () => _confirmLogout(context, isBm),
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
      },
    );
  }

  Widget _buildMenuItem({
    required String title,
    required VoidCallback onTap,
    Color? textColor,
    Widget? trailing,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: textColor ?? AppColors.primary,
                letterSpacing: 0.2,
              ),
            ),
            if (trailing != null) trailing,
          ],
        ),
      ),
    );
  }
}

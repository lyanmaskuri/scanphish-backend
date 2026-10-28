import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class DetailRow extends StatelessWidget {
  final String label;
  final String status;
  final String subtitle;
  final VoidCallback? onTap;
  final bool isLink;

  const DetailRow({
    super.key,
    required this.label,
    required this.status,
    required this.subtitle,
    this.onTap,
    this.isLink = false,
  });

  @override
  Widget build(BuildContext context) {
    final isBad = status == "Suspicious";
    final color =
        isBad
            ? AppColors.warning
            : status == "Phishing"
            ? AppColors.danger
            : AppColors.safe;

    final isPhishing = status == "Phishing";
    final card = Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.border,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isLink) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 2, right: 10),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isPhishing || isBad
                          ? Icons.link_off_rounded
                          : Icons.link_rounded,
                      size: 18,
                      color: color,
                    ),
                  ),
                ),
              ],
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: isLink ? AppColors.primary : AppColors.textPrimary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    decoration: isLink ? TextDecoration.underline : null,
                    decorationColor: AppColors.primary.withValues(alpha: 0.5),
                  ),
                  softWrap: true,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: color.withValues(alpha: 0.3)),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 10.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            softWrap: true,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              height: 1.4,
            ),
          ),
          if (isLink && !(isPhishing || isBad)) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    isPhishing || isBad
                        ? Icons.security_rounded
                        : Icons.open_in_new_rounded,
                    size: 14,
                    color: color,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      isPhishing || isBad
                          ? 'Threat blocked • Tap to see why'
                          : 'Verified • Tap to open safely',
                      softWrap: true,
                      style: TextStyle(
                        color: color,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );

    if (onTap != null) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: card,
        ),
      );
    }

    return card;
  }
}

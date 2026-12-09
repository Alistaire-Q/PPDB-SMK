import 'package:flutter/material.dart';
import 'package:ppdb_smk/core/constants/app_theme.dart';

/// Reusable status badge widget
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    this.color,
    this.icon,
  });

  final String label;
  final Color? color;
  final IconData? icon;

  factory StatusBadge.success(String label) {
    return StatusBadge(
      label: label,
      color: AppColors.success,
      icon: Icons.check_circle,
    );
  }

  factory StatusBadge.warning(String label) {
    return StatusBadge(
      label: label,
      color: AppColors.warning,
      icon: Icons.access_time,
    );
  }

  factory StatusBadge.error(String label) {
    return StatusBadge(
      label: label,
      color: AppColors.error,
      icon: Icons.cancel,
    );
  }

  factory StatusBadge.info(String label) {
    return StatusBadge(
      label: label,
      color: AppColors.info,
      icon: Icons.info,
    );
  }

  @override
  Widget build(BuildContext context) {
    final badgeColor = color ?? AppColors.info;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: badgeColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: badgeColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: badgeColor),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: badgeColor,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

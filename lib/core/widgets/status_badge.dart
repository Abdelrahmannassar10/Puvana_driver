import 'package:flutter/material.dart';
import '../localization/strings.dart';
import '../theme/app_colors.dart';

class StatusBadge extends StatelessWidget {
  final String status;

  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final config = _config(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: config.color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        config.label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: config.color,
        ),
      ),
    );
  }

  _BadgeConfig _config(BuildContext context) {
    switch (status) {
      case 'pending':
        return _BadgeConfig(AppColors.textSecondary, AppStrings.get('pending', context));
      case 'in_progress':
        return _BadgeConfig(AppColors.primaryTeal, AppStrings.get('inProgress', context));
      case 'delivered':
        return _BadgeConfig(AppColors.success, AppStrings.get('delivered', context));
      case 'not_delivered':
        return _BadgeConfig(AppColors.error, AppStrings.get('couldNotDeliver', context));
      case 'planned':
        return _BadgeConfig(AppColors.infoNavy, AppStrings.get('planned', context));
      case 'completed':
        return _BadgeConfig(AppColors.success, AppStrings.get('completed', context));
      default:
        return _BadgeConfig(AppColors.textSecondary, status);
    }
  }
}

class _BadgeConfig {
  final Color color;
  final String label;
  _BadgeConfig(this.color, this.label);
}

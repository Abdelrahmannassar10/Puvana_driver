import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/localization/strings.dart';
import '../../core/localization/locale_provider.dart';
import '../../services/driver_service.dart';
import '../../services/service_providers.dart';
import '../../services/tracking_service.dart';
import '../auth/auth_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final driver = authState.driver;
    final currentLocale = ref.watch(localeProvider);
    final isArabic = currentLocale.languageCode == 'ar';
    final trackingService = ref.read(trackingServiceProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.get('profileTitle', context),
            style: AppTextStyles.headlineSmall),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 20),
            CircleAvatar(
              radius: 48,
              backgroundColor: AppColors.primaryTeal.withValues(alpha: 0.15),
              child: Text(
                (driver?.name.isNotEmpty == true)
                    ? driver!.name[0].toUpperCase()
                    : 'D',
                style: const TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryTeal,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(driver?.name ?? 'Driver',
                style: AppTextStyles.headlineSmall),
            const SizedBox(height: 4),
            Text(driver?.workerCode ?? '',
                style: AppTextStyles.bodyMedium),
            const SizedBox(height: 24),
            Card(
              margin: EdgeInsets.zero,
              child: SwitchListTile(
                secondary: Icon(
                  driver?.isOnline == true
                      ? Icons.wifi
                      : Icons.wifi_off,
                  color: driver?.isOnline == true
                      ? AppColors.success
                      : AppColors.textSecondary,
                ),
                title: Text(
                  driver?.isOnline == true
                      ? AppStrings.get('online', context)
                      : AppStrings.get('offline', context),
                  style: AppTextStyles.titleMedium,
                ),
                value: driver?.isOnline == true,
                activeColor: AppColors.success,
                onChanged: (value) async {
                  final updated = await ref
                      .read(driverServiceProvider)
                      .updateOnlineStatus(value);
                  if (value) {
                    trackingService.startTracking();
                  } else {
                    trackingService.stopTracking();
                  }
                  ref.read(authProvider.notifier).updateDriver(updated);
                },
              ),
            ),
            const SizedBox(height: 24),
            Card(
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  _menuItem(
                    icon: Icons.person_outline,
                    title: AppStrings.get('accountDetails', context),
                    onTap: () {},
                  ),
                  const Divider(height: 1, indent: 56),
                  _menuItem(
                    icon: Icons.language,
                    title: AppStrings.get('language', context),
                    trailing: Text(
                      isArabic
                          ? AppStrings.get('arabic', context)
                          : AppStrings.get('english', context),
                      style: const TextStyle(
                        color: AppColors.primaryTeal,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onTap: () {
                      ref.read(localeProvider.notifier).setLocale(
                            isArabic ? 'en' : 'ar',
                          );
                    },
                  ),
                  const Divider(height: 1, indent: 56),
                  _menuItem(
                    icon: Icons.help_outline,
                    title: AppStrings.get('helpSupport', context),
                    onTap: () {},
                  ),
                ],
              ),
            ),
            const Spacer(),
              SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                onPressed: () async {
                  trackingService.stopTracking();
                  if (driver?.isOnline == true) {
                    ref.read(driverServiceProvider).updateOnlineStatus(false);
                  }
                  await ref.read(authProvider.notifier).logout();
                  if (context.mounted) context.go('/login');
                },
                icon: const Icon(Icons.logout, color: AppColors.error),
                label: Text(
                    AppStrings.get('logOut', context),
                    style: const TextStyle(
                        color: AppColors.error,
                        fontSize: 16,
                        fontWeight: FontWeight.w600)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.error),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(32),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _menuItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Widget? trailing,
  }) {
    return ListTile(
      leading: Icon(icon, color: AppColors.textSecondary),
      title: Text(title, style: AppTextStyles.titleMedium),
      trailing: trailing ??
          const Icon(Icons.chevron_right, color: AppColors.textSecondary),
      onTap: onTap,
    );
  }
}

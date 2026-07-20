import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/localization/strings.dart';
import '../../core/widgets/puvana_button.dart';
import '../../core/widgets/status_badge.dart';
import 'daily_route_provider.dart';

class ActiveDeliveryScreen extends ConsumerWidget {
  const ActiveDeliveryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routeState = ref.watch(dailyRouteProvider);
    final stop = routeState.route?.currentStop;

    if (stop == null) {
      return Scaffold(
        appBar: AppBar(title: Text(AppStrings.get('delivery', context))),
        body: Center(child: Text(AppStrings.get('noActiveDelivery', context))),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.get('activeDelivery', context)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StatusBadge(status: stop.status),
            const SizedBox(height: 16),
            Text(stop.name, style: AppTextStyles.headlineMedium),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.location_on_outlined,
                    size: 18, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                Text(
                  '${stop.lat.toStringAsFixed(6)}, ${stop.lng.toStringAsFixed(6)}',
                  style: AppTextStyles.bodyMedium,
                ),
              ],
            ),
            if (stop.etaMinutes != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.timer_outlined,
                      size: 18, color: AppColors.textSecondary),
                  const SizedBox(width: 6),
                  Text(
                    '${stop.etaMinutes} min away',
                    style: AppTextStyles.bodyMedium,
                  ),
                ],
              ),
            ],
            const SizedBox(height: 32),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${AppStrings.get('stopOf', context)} #${stop.order}',
                        style: AppTextStyles.titleMedium),
                    const Divider(height: 24),
                    _infoRow(AppStrings.get('status', context), stop.status),
                    if (stop.distanceMeters != null)
                      _infoRow(AppStrings.get('distance', context),
                          '${stop.distanceMeters!.toStringAsFixed(0)} m'),
                    if (stop.arrivedAt != null)
                      _infoRow(AppStrings.get('arrived', context),
                          stop.arrivedAt!.toLocal().toString().substring(0, 19)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
            if (stop.status == 'in_progress') ...[
              PuvanaButton(
                label: AppStrings.get('markDelivered', context),
                onPressed: () {
                  ref.read(dailyRouteProvider.notifier).updateStopStatus(
                        stopId: stop.id,
                        status: 'delivered',
                      );
                  context.pop();
                },
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton(
                  onPressed: () {
                    ref.read(dailyRouteProvider.notifier).updateStopStatus(
                          stopId: stop.id,
                          status: 'not_delivered',
                        );
                    context.pop();
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.error),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(32),
                    ),
                  ),
                  child: Text(AppStrings.get('couldNotDeliver', context),
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600)),
                ),
              ),
            ],
            if (stop.status == 'planned') ...[
              PuvanaButton(
                label: AppStrings.get('startRoute', context),
                onPressed: () {
                  ref.read(dailyRouteProvider.notifier).startRoute();
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTextStyles.bodyMedium),
          Text(value, style: AppTextStyles.titleMedium),
        ],
      ),
    );
  }
}

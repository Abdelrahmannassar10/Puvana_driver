import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/localization/strings.dart';
import '../../core/widgets/puvana_button.dart';
import '../../core/widgets/status_badge.dart';
import '../../services/directions_service.dart';
import 'daily_route_provider.dart';

class ActiveDeliveryScreen extends ConsumerWidget {
  const ActiveDeliveryScreen({super.key});

  String _formatDistance(int meters) {
    if (meters >= 1000) {
      return '${(meters / 1000).toStringAsFixed(1)} km';
    }
    return '$meters m';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routeState = ref.watch(dailyRouteProvider);
    final route = routeState.route;
    final stop = route?.currentStop;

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
            Center(
              child: Column(
                children: [
                  Text(
                    '${AppStrings.get('stopOf', context)} ${stop.order} ${AppStrings.get('of', context)} ${route!.stops.length}',
                    style: AppTextStyles.labelSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(stop.name, style: AppTextStyles.headlineMedium, textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  StatusBadge(status: stop.status),
                ],
              ),
            ),
            const SizedBox(height: 32),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(AppStrings.get('delivery', context),
                        style: AppTextStyles.titleLarge),
                    const Divider(height: 20),
                    if (stop.distanceMeters != null)
                      _infoRow(AppStrings.get('distance', context),
                          _formatDistance(stop.distanceMeters!.toInt())),
                    if (stop.etaMinutes != null)
                      _infoRow('ETA',
                          '${stop.etaMinutes} ${AppStrings.get('min', context)}'),
                    _infoRow(AppStrings.get('status', context), stop.status),
                    if (stop.startedAt != null)
                      _infoRow('Started',
                          stop.startedAt!.toLocal().toString().substring(0, 19)),
                    if (stop.completedAt != null)
                      _infoRow('Completed',
                          stop.completedAt!.toLocal().toString().substring(0, 19)),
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

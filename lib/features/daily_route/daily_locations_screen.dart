import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/localization/strings.dart';
import '../../core/widgets/stop_card.dart';
import '../../services/location_provider.dart';
import '../saved_locations/map_picker_dialog.dart';
import '../saved_locations/saved_locations_provider.dart';
import 'daily_route_provider.dart';

class DailyLocationsScreen extends ConsumerStatefulWidget {
  const DailyLocationsScreen({super.key});

  @override
  ConsumerState<DailyLocationsScreen> createState() =>
      _DailyLocationsScreenState();
}

class _DailyLocationsScreenState extends ConsumerState<DailyLocationsScreen> {
  final Set<String> _selectedIds = {};

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(savedLocationsProvider.notifier).load();
      ref.read(dailyRouteProvider.notifier).loadRoute();
    });
  }

  Future<void> _saveRoute() async {
    if (_selectedIds.isEmpty) return;
    final loc = ref.read(userLocationProvider);
    final lat = loc?.latitude ?? 24.7136;
    final lng = loc?.longitude ?? 46.6753;

    await ref.read(dailyRouteProvider.notifier).planRoute(
          currentLat: lat,
          currentLng: lng,
          locationIds: _selectedIds.toList(),
        );

    if (mounted) context.go('/home');
  }

  Future<void> _modifyRoute() async {
    if (_selectedIds.isEmpty) return;
    final loc = ref.read(userLocationProvider);
    final lat = loc?.latitude ?? 24.7136;
    final lng = loc?.longitude ?? 46.6753;

    await ref.read(dailyRouteProvider.notifier).modifyRoute(
          currentLat: lat,
          currentLng: lng,
          addLocationIds: _selectedIds.toList(),
        );

    if (mounted) context.go('/home');
  }

  Future<void> _removeStop(String stopId) async {
    final loc = ref.read(userLocationProvider);
    final lat = loc?.latitude ?? 24.7136;
    final lng = loc?.longitude ?? 46.6753;

    await ref.read(dailyRouteProvider.notifier).modifyRoute(
          currentLat: lat,
          currentLng: lng,
          removeStopIds: [stopId],
        );

    if (mounted) ref.read(dailyRouteProvider.notifier).loadRoute();
  }

  @override
  Widget build(BuildContext context) {
    final savedState = ref.watch(savedLocationsProvider);
    final routeState = ref.watch(dailyRouteProvider);
    final existingRoute = routeState.route;
    final isModify = existingRoute != null &&
        (existingRoute.status == 'planned' ||
            existingRoute.status == 'in_progress');

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isModify ? AppStrings.get('modifyRoute', context) : AppStrings.get('dailyLocations', context),
          style: AppTextStyles.headlineSmall,
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primaryTeal,
        onPressed: () async {
          final userLoc = ref.read(userLocationProvider);
          final result = await showMapPickerDialog(
            context,
            initialPosition: userLoc,
          );
          if (result != null && mounted) {
            final created =
                await ref.read(savedLocationsProvider.notifier).add(
                      name: result.name,
                      lat: result.lat,
                      lng: result.lng,
                    );
            if (created != null && mounted) {
              if (isModify) {
                await ref.read(dailyRouteProvider.notifier).modifyRoute(
                      currentLat: userLoc?.latitude ?? 24.7136,
                      currentLng: userLoc?.longitude ?? 46.6753,
                      addLocationIds: [created.id],
                    );
                if (mounted) ref.read(dailyRouteProvider.notifier).loadRoute();
              } else {
                setState(() => _selectedIds.add(created.id));
              }
            }
          }
        },
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text(AppStrings.get('addNew', context), style: const TextStyle(color: Colors.white)),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isModify)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Text(AppStrings.get('currentRoute', context),
                  style: AppTextStyles.titleLarge),
            ),
          if (isModify && !routeState.loading)
            Expanded(
              flex: 3,
              child: ListView.builder(
                padding: const EdgeInsets.only(bottom: 8),
                itemCount: existingRoute.stops.length,
                itemBuilder: (context, index) {
                  final stop = existingRoute.stops[index];
                  return Dismissible(
                    key: Key(stop.id),
                    direction: DismissDirection.endToStart,
                    confirmDismiss: (_) async {
                      await _removeStop(stop.id);
                      return false;
                    },
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      margin: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(Icons.delete_outline,
                          color: AppColors.error),
                    ),
                    child: StopCard(
                      stop: stop,
                      isCurrent: index == existingRoute.currentStopIndex,
                    ),
                  );
                },
              ),
            ),
          if (isModify)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
              child: Text(AppStrings.get('addMoreLocations', context),
                  style: AppTextStyles.titleMedium),
            ),
          if (!isModify)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Text(AppStrings.get('selectLocations', context),
                  style: AppTextStyles.titleMedium),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(
              isModify
                  ? AppStrings.get('swipeToRemove', context)
                  : AppStrings.get('tapToToggle', context),
              style: AppTextStyles.bodyMedium,
            ),
          ),
          if (savedState.locations.isEmpty && !savedState.loading)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.location_on_outlined,
                        size: 64, color: AppColors.textSecondary),
                    const SizedBox(height: 16),
                    Text(AppStrings.get('noSavedLocations', context),
                        style: AppTextStyles.titleMedium),
                    const SizedBox(height: 8),
                    Text(AppStrings.get('tapToAdd', context),
                        style: AppTextStyles.bodyMedium),
                  ],
                ),
              ),
            )
          else
            Expanded(
              child: savedState.loading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.builder(
                      padding: const EdgeInsets.only(bottom: 100),
                      itemCount: savedState.locations.length,
                      itemBuilder: (context, index) {
                        final loc = savedState.locations[index];
                        final isSelected = _selectedIds.contains(loc.id);
                        return Card(
                          margin: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 4),
                          child: InkWell(
                            onTap: () {
                              setState(() {
                                if (isSelected) {
                                  _selectedIds.remove(loc.id);
                                } else {
                                  _selectedIds.add(loc.id);
                                }
                              });
                            },
                            borderRadius: BorderRadius.circular(16),
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: ListTile(
                                leading: Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? AppColors.primaryTeal
                                        : AppColors.primaryTeal
                                            .withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    isSelected
                                        ? Icons.check_circle
                                        : Icons.location_on,
                                    color: isSelected
                                        ? AppColors.white
                                        : AppColors.primaryTeal,
                                  ),
                                ),
                                title: Text(loc.name,
                                    style: AppTextStyles.titleMedium),
                                subtitle: Text(
                                  '${loc.lat.toStringAsFixed(4)}, ${loc.lng.toStringAsFixed(4)}',
                                  style: AppTextStyles.bodyMedium,
                                ),
                                trailing: isSelected
                                    ? const Icon(Icons.check_circle,
                                        color: AppColors.primaryTeal)
                                    : const Icon(Icons.circle_outlined,
                                        color: AppColors.textSecondary),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          if (!isModify)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: ElevatedButton.icon(
                onPressed: _selectedIds.isEmpty ? null : _saveRoute,
                icon: const Icon(Icons.route, size: 20),
                label: Text(
                  _selectedIds.isEmpty
                      ? AppStrings.get('selectLocationsFirst', context)
                      : '${AppStrings.get('saveRoute', context)} (${_selectedIds.length})',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryTeal,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor:
                      AppColors.primaryTeal.withValues(alpha: 0.4),
                  disabledForegroundColor:
                      Colors.white.withValues(alpha: 0.6),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
          if (isModify && _selectedIds.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: ElevatedButton.icon(
                onPressed: _modifyRoute,
                icon: const Icon(Icons.add_circle_outline, size: 20),
                label: Text(
                  '${AppStrings.get('addToRoute', context)} (${_selectedIds.length})',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryTeal,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
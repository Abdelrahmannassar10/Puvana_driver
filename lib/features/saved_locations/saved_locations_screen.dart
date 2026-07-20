import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/localization/strings.dart';
import '../../services/location_provider.dart';
import 'map_picker_dialog.dart';
import 'saved_locations_provider.dart';

class SavedLocationsScreen extends ConsumerStatefulWidget {
  const SavedLocationsScreen({super.key});

  @override
  ConsumerState<SavedLocationsScreen> createState() =>
      _SavedLocationsScreenState();
}

class _SavedLocationsScreenState extends ConsumerState<SavedLocationsScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
        () => ref.read(savedLocationsProvider.notifier).load());
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(savedLocationsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.get('savedLocationsTitle', context),
            style: AppTextStyles.headlineSmall),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primaryTeal,
        onPressed: _showAddDialog,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: state.loading
          ? const Center(child: CircularProgressIndicator())
          : state.locations.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.bookmark_outline,
                          size: 64, color: AppColors.textSecondary),
                      const SizedBox(height: 16),
                      Text(AppStrings.get('noSavedLocations', context),
                          style: AppTextStyles.titleMedium),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(top: 8, bottom: 80),
                  itemCount: state.locations.length,
                  itemBuilder: (context, index) {
                    final loc = state.locations[index];
                    return Card(
                      child: ListTile(
                        leading: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.primaryTeal.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.location_on,
                              color: AppColors.primaryTeal),
                        ),
                        title: Text(loc.name,
                            style: AppTextStyles.titleMedium),
                        subtitle: Text(
                          '${loc.lat.toStringAsFixed(4)}, ${loc.lng.toStringAsFixed(4)}',
                          style: AppTextStyles.bodyMedium,
                        ),
                      ),
                    );
                  },
                ),
    );
  }

  void _showAddDialog() async {
    final userLoc = ref.read(userLocationProvider);
    final result = await showMapPickerDialog(
      context,
      initialPosition: userLoc,
    );
    if (result != null && mounted) {
      ref.read(savedLocationsProvider.notifier).add(
            name: result.name,
            lat: result.lat,
            lng: result.lng,
          );
    }
  }
}

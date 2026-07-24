import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/localization/strings.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/daily_route.dart';
import '../../models/stop.dart';
import '../../services/directions_service.dart';
import '../../services/location_provider.dart';
import '../../services/navigation_provider.dart';
import '../daily_route/daily_route_provider.dart';

const _defaultLoc = LatLng(24.7136, 46.6753);

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  GoogleMapController? _mapController;
  final Set<Marker> _markers = {};
  final Set<Polyline> _polylines = {};
  LatLng? _lastCameraTarget;
  bool _cameraFollowing = false;
  StreamSubscription? _routeSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(dailyRouteProvider.notifier).loadRoute();
    });
  }

  void _startNavigationForStop(double lat, double lng) {
    ref.read(navigationProvider.notifier).startNavigation(
          destLat: lat,
          destLng: lng,
        );
    setState(() => _cameraFollowing = true);
  }

  void _navigateToNextStop(double lat, double lng) {
    ref.read(navigationProvider.notifier).navigateToNext(
          destLat: lat,
          destLng: lng,
        );
    setState(() => _cameraFollowing = true);
  }

  void _stopNavigation() {
    ref.read(navigationProvider.notifier).stopNavigation();
    setState(() => _cameraFollowing = false);
  }

  void _centerOnUser() {
    final userLoc = ref.read(userLocationProvider);
    if (userLoc != null && _mapController != null) {
      _mapController!.animateCamera(CameraUpdate.newLatLngZoom(userLoc, 14));
    } else {
      ref.read(locationProvider.notifier).fetchLocation().then((_) {
        final loc = ref.read(userLocationProvider);
        if (loc != null && _mapController != null) {
          _mapController!.animateCamera(CameraUpdate.newLatLngZoom(loc, 14));
        }
      });
    }
  }

  void _updateMap(RouteStop? currentStop) {
    final userLoc = ref.read(userLocationProvider);
    final navState = ref.read(navigationProvider);
    final markers = <Marker>{};
    final polylines = <Polyline>{};

    if (userLoc != null) {
      markers.add(Marker(
        markerId: const MarkerId('user'),
        position: userLoc,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
        infoWindow: const InfoWindow(title: 'You are here'),
      ));
    }

    if (currentStop != null) {
      markers.add(Marker(
        markerId: const MarkerId('stop'),
        position: LatLng(currentStop.lat, currentStop.lng),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        infoWindow: InfoWindow(title: currentStop.name),
      ));
    }

    if (navState.polylinePoints.isNotEmpty) {
      polylines.add(Polyline(
        polylineId: const PolylineId('route'),
        points: navState.polylinePoints,
        color: const Color(0xFF2196F3),
        width: 5,
      ));
    }

    setState(() {
      _markers..clear()..addAll(markers);
      _polylines..clear()..addAll(polylines);
    });
  }

  void _handleStopAction(String status) {
    final routeState = ref.read(dailyRouteProvider);
    final stop = routeState.route?.currentStop;
    if (stop == null) return;

    ref.read(dailyRouteProvider.notifier).updateStopStatus(
          stopId: stop.id,
          status: status,
        );
  }

  void _showMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.route),
                title: Text(AppStrings.get('registerDaily', context)),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push('/daily');
                },
              ),
              ListTile(
                leading: const Icon(Icons.bookmark),
                title: Text(AppStrings.get('savedLocations', context)),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push('/saved');
                },
              ),
              ListTile(
                leading: const Icon(Icons.list_alt),
                title: Text(AppStrings.get('todayRoute', context)),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push('/daily');
                },
              ),
              ListTile(
                leading: const Icon(Icons.person),
                title: Text(AppStrings.get('profile', context)),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push('/profile');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDistance(int meters) {
    if (meters >= 1000) {
      return '${(meters / 1000).toStringAsFixed(1)} km';
    }
    return '$meters m';
  }

  String _formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    if (minutes >= 60) {
      final hours = minutes ~/ 60;
      final mins = minutes % 60;
      return '${hours}h ${mins}min';
    }
    return '$minutes min';
  }

  @override
  void dispose() {
    _routeSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final routeState = ref.watch(dailyRouteProvider);
    final locState = ref.watch(locationProvider);
    final userLoc = ref.watch(userLocationProvider);
    final navState = ref.watch(navigationProvider);
    final route = routeState.route;
    final currentStop = route?.currentStop;
    final mapCenter = userLoc ?? _defaultLoc;

    final isRouteActive = route != null &&
        (route.status == 'planned' || route.status == 'in_progress');

    // Auto-start / update navigation based on route changes
    ref.listen<DailyRouteState>(dailyRouteProvider, (prev, next) {
      final nav = ref.read(navigationProvider);
      final nextStop = next.route?.currentStop;

      if (next.route?.status == 'in_progress' &&
          nextStop != null &&
          !nav.isNavigating) {
        _startNavigationForStop(nextStop.lat, nextStop.lng);
        return;
      }

      if (nav.isNavigating &&
          next.route?.status == 'in_progress' &&
          nextStop != null &&
          prev?.route?.currentStop?.id != nextStop.id) {
        _navigateToNextStop(nextStop.lat, nextStop.lng);
        return;
      }

      if (next.route?.status == 'completed' && nav.isNavigating) {
        _stopNavigation();
      }
    });

    // Camera follow during navigation
    if (_cameraFollowing && userLoc != null && _mapController != null) {
      if (_lastCameraTarget == null ||
          DirectionsService.calculateDistance(_lastCameraTarget!, userLoc) >
              30) {
        _mapController!
            .animateCamera(CameraUpdate.newLatLngZoom(userLoc, 15));
        _lastCameraTarget = userLoc;
      }
    }

    _updateMap(currentStop);

    return Scaffold(
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition:
                CameraPosition(target: mapCenter, zoom: 14),
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            markers: _markers,
            polylines: _polylines,
            onMapCreated: (controller) {
              _mapController = controller;
            },
            onCameraMoveStarted: () {
              if (_cameraFollowing) {
                setState(() => _cameraFollowing = false);
              }
            },
          ),
          if (locState.error != null)
            Positioned(
              top: MediaQuery.of(context).padding.top + 60,
              left: 16,
              right: 16,
              child: Material(
                elevation: 4,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.location_off,
                          color: Colors.orange.shade700, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          locState.error!,
                          style: TextStyle(
                              fontSize: 13, color: Colors.orange.shade900),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
            left: 16,
            right: 16,
            child: Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: InkWell(
                    onTap: () => _showMenu(context),
                    child: const Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(Icons.menu, color: AppColors.textPrimary),
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: InkWell(
                    onTap: _centerOnUser,
                    child: const Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(Icons.my_location,
                          color: AppColors.primaryTeal),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Navigation / Route bottom card
          if (isRouteActive)
            Positioned(
              left: 16,
              right: 16,
              bottom: MediaQuery.of(context).padding.bottom + 16,
              child: _buildBottomCard(route, currentStop, navState),
            ),
          // Empty state
          if (!isRouteActive && !routeState.loading)
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (routeState.error != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Text(
                          routeState.error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: AppColors.error, fontSize: 14),
                        ),
                      )
                    else ...[
                      Card(
                        margin: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 32, vertical: 40),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 88,
                                height: 88,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: route != null &&
                                          route.status == 'completed'
                                      ? AppColors.success
                                          .withValues(alpha: 0.1)
                                      : AppColors.primaryTeal
                                          .withValues(alpha: 0.1),
                                ),
                                child: Icon(
                                  route != null &&
                                          route.status == 'completed'
                                      ? Icons.check_circle_rounded
                                      : Icons.map_outlined,
                                  size: 44,
                                  color: route != null &&
                                          route.status == 'completed'
                                      ? AppColors.success
                                      : AppColors.primaryTeal,
                                ),
                              ),
                              const SizedBox(height: 24),
                              Text(
                                route != null &&
                                        route.status == 'completed'
                                    ? AppStrings.get(
                                        'routeCompleted', context)
                                    : AppStrings.get(
                                        'noActiveRoute', context),
                                style: AppTextStyles.titleLarge,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                route != null &&
                                        route.status == 'completed'
                                    ? AppStrings.get(
                                        'registerNewRoute', context)
                                    : AppStrings.get(
                                        'registerLocations', context),
                                style: AppTextStyles.bodyMedium,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 28),
                              SizedBox(
                                width: double.infinity,
                                height: 52,
                                child: ElevatedButton.icon(
                                  onPressed: () => context.push('/daily'),
                                  icon: const Icon(Icons.route,
                                      color: Colors.white, size: 20),
                                  label: Text(
                                    AppStrings.get(
                                        'registerDailyLocations', context),
                                    style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primaryTeal,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.circular(16),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          if (routeState.loading)
            const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }

  Widget _buildBottomCard(
    DailyRoute route,
    RouteStop? currentStop,
    NavigationState navState,
  ) {
    final isNavActive = navState.isNavigating;

    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: Colors.white.withValues(alpha: 0.95),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.3),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header row
              Row(
                children: [
                  const Icon(Icons.route,
                      color: AppColors.primaryTeal, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    isNavActive
                        ? AppStrings.get('driving', context)
                        : AppStrings.get('routePlanned', context),
                    style: AppTextStyles.labelSmall
                        .copyWith(color: AppColors.primaryTeal),
                  ),
                  const Spacer(),
                  if (isNavActive && navState.currentSpeed != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.primaryTeal.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${navState.currentSpeed!.toStringAsFixed(0)} km/h',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryTeal,
                        ),
                      ),
                    ),
                  if (!isNavActive) StatusBadge(status: route.status),
                ],
              ),
              // Stop info
              if (currentStop != null) ...[
                const SizedBox(height: 12),
                Text(currentStop.name, style: AppTextStyles.titleLarge),
                const SizedBox(height: 4),
                if (isNavActive && navState.distanceRemaining != null)
                  Row(
                    children: [
                      const Icon(Icons.timer_outlined,
                          size: 16, color: AppColors.textSecondary),
                      const SizedBox(width: 4),
                      Text(
                        '${_formatDuration(navState.durationRemaining!)} · ${_formatDistance(navState.distanceRemaining!)}',
                        style: AppTextStyles.bodyMedium,
                      ),
                    ],
                  ),
                if (!isNavActive && currentStop.etaMinutes != null)
                  Text(
                    '${currentStop.etaMinutes} min · ${currentStop.distanceMeters?.toStringAsFixed(0) ?? "--"} m',
                    style: AppTextStyles.bodyMedium,
                  ),
              ],
              const SizedBox(height: 8),
              Text(
                '${AppStrings.get('stopOf', context)} ${route.currentStopIndex + 1} ${AppStrings.get('of', context)} ${route.stops.length}',
                style: AppTextStyles.labelSmall,
              ),
              // Action buttons
              const SizedBox(height: 16),
              if (route.status == 'planned' && !isNavActive)
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      ref.read(dailyRouteProvider.notifier).startRoute();
                    },
                    icon: const Icon(Icons.play_arrow_rounded,
                        color: Colors.white, size: 28),
                    label: Text(
                      AppStrings.get('startDelivery', context),
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      foregroundColor: Colors.white,
                      elevation: 2,
                      shadowColor: AppColors.success.withValues(alpha: 0.4),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
              if (isNavActive && !navState.isNearDestination)
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: () => context.push('/active_delivery'),
                    icon: const Icon(Icons.info_outline, size: 20),
                    label: Text(
                      AppStrings.get('details', context),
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
                    ),
                  ),
                ),
              if (navState.isNearDestination) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.location_on,
                          color: AppColors.success, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          AppStrings.get('youHaveArrived', context),
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppColors.success,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: () => context.push('/active_delivery'),
                        child: const Icon(Icons.info_outline,
                            color: AppColors.success, size: 20),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: () => _handleStopAction('delivered'),
                    icon: const Icon(Icons.check_circle, size: 20),
                    label: Text(
                      AppStrings.get('delivered', context),
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        _handleStopAction('not_delivered'),
                    icon: const Icon(Icons.cancel_outlined, size: 20),
                    label: Text(
                      AppStrings.get('couldNotDeliver', context),
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      side: const BorderSide(color: AppColors.error),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/localization/strings.dart';
import '../../models/daily_route.dart';
import '../../models/driver.dart';
import '../../services/service_providers.dart';
import 'admin_provider.dart';

class AdminDriverDetailScreen extends ConsumerStatefulWidget {
  final Driver driver;

  const AdminDriverDetailScreen({super.key, required this.driver});

  @override
  ConsumerState<AdminDriverDetailScreen> createState() =>
      _AdminDriverDetailScreenState();
}

class _AdminDriverDetailScreenState
    extends ConsumerState<AdminDriverDetailScreen> {
  bool _deleting = false;
  List<DailyRoute> _routes = [];
  bool _routesLoading = true;
  String? _routesError;

  GoogleMapController? _mapController;
  Timer? _locationTimer;
  LatLng? _driverLocation;
  bool _locationLoading = false;

  @override
  void initState() {
    super.initState();
    _loadRoutes();
    if (widget.driver.isOnline) {
      _startLocationPolling();
    }
  }

  @override
  void dispose() {
    _locationTimer?.cancel();
    super.dispose();
  }

  void _startLocationPolling() {
    _locationTimer?.cancel();
    _fetchLocation();
    _locationTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _fetchLocation();
    });
  }

  Future<void> _fetchLocation() async {
    if (!mounted) return;
    setState(() => _locationLoading = true);
    final adminService = ref.read(adminServiceProvider);
    final loc = await adminService.getDriverLocation(widget.driver.id);
    if (loc != null && loc['lat'] != null && loc['lng'] != null) {
      final lat = (loc['lat'] as num).toDouble();
      final lng = (loc['lng'] as num).toDouble();
      if (mounted) {
        setState(() {
          _driverLocation = LatLng(lat, lng);
          _locationLoading = false;
        });
        _animateToDriver();
      }
    } else {
      if (mounted) setState(() => _locationLoading = false);
    }
  }

  void _animateToDriver() {
    if (_driverLocation != null && _mapController != null) {
      _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(_driverLocation!, 15),
      );
    }
  }

  Future<void> _loadRoutes() async {
    setState(() {
      _routesLoading = true;
      _routesError = null;
    });
    try {
      final routes = await ref
          .read(adminDriversProvider.notifier)
          .getDriverRoutes(widget.driver.id);
      if (mounted) {
        setState(() {
          _routes = routes;
          _routesLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _routesError = e.toString();
          _routesLoading = false;
        });
      }
    }
  }

  Future<void> _toggleStatus() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(widget.driver.isActive
            ? AppStrings.get('suspendDriver', context)
            : AppStrings.get('activateDriver', context)),
        content: Text(widget.driver.isActive
            ? AppStrings.get('suspendConfirm', context)
            : AppStrings.get('activateConfirm', context)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(AppStrings.get('cancel', context)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              widget.driver.isActive
                  ? AppStrings.get('suspend', context)
                  : AppStrings.get('activate', context),
              style: TextStyle(
                color: widget.driver.isActive
                    ? AppColors.error
                    : AppColors.success,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      ref.read(adminDriversProvider.notifier).toggleStatus(
            widget.driver.id,
            !widget.driver.isActive,
          );
    }
  }

  void _confirmDelete() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppStrings.get('deleteDriver', context)),
        content: Text(AppStrings.get('deleteConfirm', context)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(AppStrings.get('cancel', context)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              setState(() => _deleting = true);
              await ref
                  .read(adminDriversProvider.notifier)
                  .deleteDriver(widget.driver.id);
              if (mounted) context.pop();
            },
            child: Text(AppStrings.get('deleteDriver', context),
                style: const TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final driver = widget.driver;

    return Scaffold(
      appBar: AppBar(
        title: Text(driver.name, style: AppTextStyles.headlineSmall),
        actions: [
          if (driver.isOnline)
            const Padding(
              padding: EdgeInsets.only(right: 4),
              child: Icon(Icons.wifi, color: AppColors.success, size: 20),
            ),
          IconButton(
            icon: Icon(
              driver.isActive ? Icons.block : Icons.check_circle,
              color: driver.isActive ? AppColors.error : AppColors.success,
            ),
            onPressed: _toggleStatus,
            tooltip: driver.isActive ? 'Suspend' : 'Activate',
          ),
        ],
      ),
      body: _deleting
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadRoutes,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildProfileHeader(driver),
                    const SizedBox(height: 24),
                    _buildLiveMap(driver),
                    const SizedBox(height: 24),
                    _buildAccountCard(driver),
                    const SizedBox(height: 16),
                    _buildActionsCard(driver),
                    const SizedBox(height: 24),
                    _buildRoutesSection(driver),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildProfileHeader(Driver driver) {
    return Column(
      children: [
        CircleAvatar(
          radius: 48,
          backgroundColor:
              AppColors.primaryTeal.withValues(alpha: 0.15),
          child: Text(
            driver.name.isNotEmpty ? driver.name[0].toUpperCase() : 'D',
            style: const TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryTeal,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: driver.isActive
                    ? AppColors.success.withValues(alpha: 0.15)
                    : AppColors.error.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                driver.isActive ? 'Active' : 'Suspended',
                style: TextStyle(
                  color: driver.isActive
                      ? AppColors.success
                      : AppColors.error,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: driver.isOnline
                    ? AppColors.success.withValues(alpha: 0.15)
                    : AppColors.textSecondary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    driver.isOnline ? Icons.wifi : Icons.wifi_off,
                    size: 14,
                    color: driver.isOnline
                        ? AppColors.success
                        : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    driver.isOnline ? 'Online' : 'Offline',
                    style: TextStyle(
                      color: driver.isOnline
                          ? AppColors.success
                          : AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLiveMap(Driver driver) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Icon(
                  driver.isOnline ? Icons.wifi : Icons.wifi_off,
                  size: 18,
                  color: driver.isOnline
                      ? AppColors.success
                      : AppColors.textSecondary,
                ),
                const SizedBox(width: 8),
                Text(
                  driver.isOnline ? 'Live Location' : 'Location',
                  style: AppTextStyles.titleLarge,
                ),
                const Spacer(),
                if (_locationLoading)
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
          ),
          SizedBox(
            height: 200,
            child: _driverLocation != null
                ? GoogleMap(
                    initialCameraPosition: CameraPosition(
                      target: _driverLocation!,
                      zoom: 15,
                    ),
                    markers: {
                      Marker(
                        markerId: const MarkerId('driver'),
                        position: _driverLocation!,
                        icon: BitmapDescriptor.defaultMarkerWithHue(
                            BitmapDescriptor.hueBlue),
                        infoWindow: InfoWindow(title: driver.name),
                      ),
                    },
                    onMapCreated: (controller) {
                      _mapController = controller;
                    },
                    myLocationButtonEnabled: false,
                    zoomControlsEnabled: true,
                  )
                : Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Column(
                        children: [
                          Icon(
                            driver.isOnline
                                ? Icons.location_searching
                                : Icons.location_off,
                            size: 40,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            driver.isOnline
                                ? 'Waiting for location...'
                                : 'Driver is offline',
                            style: AppTextStyles.bodyMedium,
                          ),
                          if (driver.isOnline)
                            TextButton(
                              onPressed: _fetchLocation,
                              child: const Text('Refresh'),
                            ),
                        ],
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountCard(Driver driver) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(AppStrings.get('accountDetails', context),
                style: AppTextStyles.titleLarge),
            const Divider(height: 24),
            _row(AppStrings.get('name', context), driver.name),
            _row(AppStrings.get('workerCode', context), driver.workerCode),
            _row('Account',
                driver.isActive ? AppStrings.get('active', context) : AppStrings.get('suspended', context)),
            _row('Online',
                driver.isOnline ? 'Online' : 'Offline'),
          ],
        ),
      ),
    );
  }

  Widget _buildActionsCard(Driver driver) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(AppStrings.get('actions', context), style: AppTextStyles.titleLarge),
            const Divider(height: 24),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _confirmDelete,
                icon: const Icon(Icons.delete_forever,
                    color: AppColors.error),
                label: Text(AppStrings.get('deleteDriver', context),
                    style: const TextStyle(color: AppColors.error)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.error),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding:
                      const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoutesSection(Driver driver) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(AppStrings.get('dailyHistory', context), style: AppTextStyles.titleLarge),
            const Spacer(),
            if (_routesLoading)
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (_routesError != null)
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Column(
                children: [
                  const Icon(Icons.error_outline,
                      size: 40, color: AppColors.error),
                  const SizedBox(height: 8),
                  Text(_routesError!,
                      style: const TextStyle(color: AppColors.error)),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _loadRoutes,
                    child: Text(AppStrings.get('retry', context)),
                  ),
                ],
              ),
            ),
          )
        else if (_routesLoading)
          const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: CircularProgressIndicator(),
            ),
          )
        else if (_routes.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Column(
                children: [
                  const Icon(Icons.route_outlined,
                      size: 48, color: AppColors.textSecondary),
                  const SizedBox(height: 12),
                  Text(AppStrings.get('noRoutesYet', context),
                      style: AppTextStyles.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    AppStrings.get('noRoutesDesc', context),
                    style: AppTextStyles.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _routes.length,
separatorBuilder: (context, index) =>
    const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final route = _routes[index];
              return _RouteHistoryCard(route: route);
            },
          ),
      ],
    );
  }

  Widget _row(String label, String value) {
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

class _RouteHistoryCard extends StatefulWidget {
  final DailyRoute route;

  const _RouteHistoryCard({required this.route});

  @override
  State<_RouteHistoryCard> createState() => _RouteHistoryCardState();
}

class _RouteHistoryCardState extends State<_RouteHistoryCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final route = widget.route;
    final delivered = route.stops
        .where((s) => s.status == 'delivered')
        .length;
    final notDelivered = route.stops
        .where((s) => s.status == 'not_delivered')
        .length;
    final pending = route.stops
        .where((s) => s.status == 'pending')
        .length;

    Color statusColor;
    String statusLabel;
    switch (route.status) {
      case 'completed':
        statusColor = AppColors.success;
        statusLabel = AppStrings.get('completed', context);
        break;
      case 'in_progress':
        statusColor = AppColors.primaryTeal;
        statusLabel = AppStrings.get('inProgress', context);
        break;
      default:
        statusColor = AppColors.textSecondary;
        statusLabel = AppStrings.get('planned', context);
    }

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => setState(() => _expanded = !_expanded),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      route.status == 'completed'
                          ? Icons.check_circle
                          : route.status == 'in_progress'
                              ? Icons.play_circle
                              : Icons.schedule,
                      color: statusColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Text(route.date,
                            style: AppTextStyles.titleMedium),
                        const SizedBox(height: 2),
                        Text(
                          '$statusLabel · ${route.stops.length} ${AppStrings.get('stops', context)}',
                          style: AppTextStyles.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${delivered + notDelivered}/${route.stops.length}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: statusColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    _expanded
                        ? Icons.expand_less
                        : Icons.expand_more,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
            if (_expanded) ...[
              const Divider(height: 1),
              if (delivered > 0 || notDelivered > 0)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                      16, 12, 16, 4),
                  child: Row(
                    children: [
                      if (delivered > 0) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.success
                                .withValues(alpha: 0.1),
                            borderRadius:
                                BorderRadius.circular(8),
                          ),
                          child: Text(
                            '$delivered ${AppStrings.get('delivered', context)}',
                            style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.success),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      if (notDelivered > 0) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.error
                                .withValues(alpha: 0.1),
                            borderRadius:
                                BorderRadius.circular(8),
                          ),
                          child: Text(
                            '$notDelivered ${AppStrings.get('missed', context)}',
                            style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.error),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      if (pending > 0) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.textSecondary
                                .withValues(alpha: 0.15),
                            borderRadius:
                                BorderRadius.circular(8),
                          ),
                          child: Text(
                            '$pending ${AppStrings.get('pending', context)}',
                            style: const TextStyle(
                                fontSize: 12,
                                color:
                                    AppColors.textSecondary),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding:
                    const EdgeInsets.fromLTRB(16, 8, 16, 12),
                itemCount: route.stops.length,
                itemBuilder: (context, i) {
                  final stop = route.stops[i];
                  IconData stopIcon;
                  Color stopColor;
                  switch (stop.status) {
                    case 'delivered':
                      stopIcon = Icons.check_circle;
                      stopColor = AppColors.success;
                      break;
                    case 'not_delivered':
                      stopIcon = Icons.cancel;
                      stopColor = AppColors.error;
                      break;
                    case 'in_progress':
                      stopIcon = Icons.play_circle;
                      stopColor = AppColors.primaryTeal;
                      break;
                    default:
                      stopIcon = Icons.circle_outlined;
                      stopColor = AppColors.textSecondary;
                  }
                  return Padding(
                    padding:
                        const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Icon(stopIcon,
                            size: 18, color: stopColor),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            stop.name,
                            style: AppTextStyles.bodyMedium,
                          ),
                        ),
                        if (stop.completedAt != null)
                          Text(
                            _formatTime(stop.completedAt!),
                            style: AppTextStyles.labelSmall,
                          ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}

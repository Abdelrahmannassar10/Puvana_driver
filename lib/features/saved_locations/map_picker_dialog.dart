import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';

class MapPickerResult {
  final String name;
  final double lat;
  final double lng;

  MapPickerResult({required this.name, required this.lat, required this.lng});
}

Future<MapPickerResult?> showMapPickerDialog(
  BuildContext context, {
  LatLng? initialPosition,
}) {
  return showDialog<MapPickerResult>(
    context: context,
    builder: (ctx) => _MapPickerDialog(initialPosition: initialPosition),
  );
}

class _MapPickerDialog extends StatefulWidget {
  final LatLng? initialPosition;

  const _MapPickerDialog({this.initialPosition});

  @override
  State<_MapPickerDialog> createState() => _MapPickerDialogState();
}

class _MapPickerDialogState extends State<_MapPickerDialog> {
  GoogleMapController? _controller;
  late LatLng _selectedLoc;
  final _nameCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedLoc =
        widget.initialPosition ?? const LatLng(24.7136, 46.6753);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _controller?.dispose();
    super.dispose();
  }

  void _onTap(LatLng loc) {
    setState(() => _selectedLoc = loc);
    _controller?.animateCamera(CameraUpdate.newLatLng(loc));
  }

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Pick Location'),
          actions: [
            TextButton(
              onPressed: () {
                final name = _nameCtrl.text.trim();
                if (name.isEmpty) return;
                Navigator.pop(
                  context,
                  MapPickerResult(
                    name: name,
                    lat: _selectedLoc.latitude,
                    lng: _selectedLoc.longitude,
                  ),
                );
              },
              child: const Text('Save',
                  style: TextStyle(color: AppColors.primaryTeal)),
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              flex: 3,
              child: GoogleMap(
                initialCameraPosition:
                    CameraPosition(target: _selectedLoc, zoom: 14),
                onMapCreated: (ctrl) {
                  _controller = ctrl;
                },
                onTap: _onTap,
                myLocationEnabled: true,
                myLocationButtonEnabled: true,
                markers: {
                  Marker(
                    markerId: const MarkerId('selected'),
                    position: _selectedLoc,
                  ),
                },
              ),
            ),
            Flexible(
              flex: 2,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Selected Location',
                        style: AppTextStyles.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      '${_selectedLoc.latitude.toStringAsFixed(6)}, ${_selectedLoc.longitude.toStringAsFixed(6)}',
                      style: AppTextStyles.bodyMedium,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Location Name',
                        prefixIcon: Icon(Icons.label_outline),
                      ),
                      textCapitalization: TextCapitalization.words,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Tap on the map to set the location',
                      style: AppTextStyles.labelSmall,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
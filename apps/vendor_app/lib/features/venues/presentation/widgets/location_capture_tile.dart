import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../../../core/theme/app_colors.dart';

typedef LocationSelected = void Function(double latitude, double longitude);

class LocationCaptureTile extends StatefulWidget {
  final double? latitude;
  final double? longitude;
  final LocationSelected onLocationSelected;

  const LocationCaptureTile({
    super.key,
    this.latitude,
    this.longitude,
    required this.onLocationSelected,
  });

  @override
  State<LocationCaptureTile> createState() => _LocationCaptureTileState();
}

class _LocationCaptureTileState extends State<LocationCaptureTile> {
  bool _isLoading = false;

  Future<void> _captureLocation() async {
    setState(() => _isLoading = true);

    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw const _LocationException(
          'Location services are disabled. Please enable them and try again.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        throw const _LocationException('Location permission was denied.');
      }
      if (permission == LocationPermission.deniedForever) {
        throw const _LocationException(
          'Location permission is permanently denied. Enable it in settings.',
        );
      }

      final position = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      widget.onLocationSelected(position.latitude, position.longitude);
    } on _LocationException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          backgroundColor: AppColors.brick,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not capture your location. Please try again.'),
          backgroundColor: AppColors.brick,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasLocation = widget.latitude != null && widget.longitude != null;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.stone),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            hasLocation
                ? '${widget.latitude!.toStringAsFixed(6)}, ${widget.longitude!.toStringAsFixed(6)}'
                : 'Location not captured',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _isLoading ? null : _captureLocation,
              icon: _isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location_outlined),
              label: Text(_isLoading ? 'Capturing...' : 'Use my location'),
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationException implements Exception {
  final String message;

  const _LocationException(this.message);
}

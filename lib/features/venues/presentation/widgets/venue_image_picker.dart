import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../logic/venue_cubit.dart';
import '../../logic/venue_state.dart';

/// Reusable image picker widget for selecting or capturing a venue image.
///
/// Reads `selectedImage` from [VenueCubit] to display a preview and forwards
/// gallery/camera selections back to the Cubit.
class VenueImagePicker extends StatefulWidget {
  /// Optional existing image URL (used when editing an existing venue).
  final String? existingImageUrl;

  const VenueImagePicker({super.key, this.existingImageUrl});

  @override
  State<VenueImagePicker> createState() => _VenueImagePickerState();
}

class _VenueImagePickerState extends State<VenueImagePicker> {
  final ImagePicker _picker = ImagePicker();

  Future<void> _pickImage(ImageSource source) async {
    final picked = await _picker.pickImage(source: source, imageQuality: 85);
    if (!mounted || picked == null) return;
    context.read<VenueCubit>().selectImage(picked);
  }
  
  Future<void> _openImageSourceSheet() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Take photo'),
              onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );

    if (!mounted || source == null) return;
    await _pickImage(source);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<VenueCubit, VenueState>(
      buildWhen: (prev, curr) =>
          prev.selectedImage != curr.selectedImage ||
          prev.isLoading != curr.isLoading,
      builder: (context, state) {
        final selectedImage = state.selectedImage;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _ImagePreview(
              selectedImage: selectedImage,
              existingImageUrl: widget.existingImageUrl,
              onClear: selectedImage != null && !state.isLoading
                  ? () => context.read<VenueCubit>().clearSelectedImage()
                  : null,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: state.isLoading ? null : _openImageSourceSheet,
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: const Text('Choose venue image'),
            ),
          ],
        );
      },
    );
  }
}

class _ImagePreview extends StatelessWidget {
  final XFile? selectedImage;
  final String? existingImageUrl;
  final VoidCallback? onClear;

  const _ImagePreview({
    required this.selectedImage,
    required this.existingImageUrl,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(12);

    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: borderRadius,
          border: Border.all(color: const Color(0xFFCBD5D1)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (selectedImage != null)
              FutureBuilder<Uint8List>(
                future: selectedImage!.readAsBytes(),
                builder: (context, snapshot) {
                  if (snapshot.hasData) {
                    return Image.memory(snapshot.data!, fit: BoxFit.cover);
                  }
                  return const Center(child: CircularProgressIndicator());
                },
              )
            else if (existingImageUrl != null && existingImageUrl!.isNotEmpty)
              Image.network(
                existingImageUrl!,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(strokeWidth: 2),
                        SizedBox(height: 8),
                        Text('Loading image...'),
                      ],
                    ),
                  );
                },
                errorBuilder: (_, _, _) => const _EmptyPreview(),
              )
            else
              const _EmptyPreview(),
            if (onClear != null)
              Positioned(
                top: 8,
                right: 8,
                child: IconButton(
                  onPressed: onClear,
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.black54,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.close, size: 18),
                  tooltip: 'Remove selected image',
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _EmptyPreview extends StatelessWidget {
  const _EmptyPreview();

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.add_photo_alternate_outlined,
          size: 40,
          color: Color(0xFF14342E),
        ),
        SizedBox(height: 8),
        Text(
          'Select or capture a venue image',
          style: TextStyle(color: Color(0xFF1E2A2B)),
        ),
      ],
    );
  }
}

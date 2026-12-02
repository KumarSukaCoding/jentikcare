import 'dart:convert';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../services/photo_firestore_service.dart';

class PhotoImage extends StatelessWidget {
  final String? data;
  final double width;
  final double height;
  final IconData placeholderIcon;
  final BoxFit fit;

  const PhotoImage({
    super.key,
    required this.data,
    required this.width,
    required this.height,
    this.placeholderIcon = Icons.photo_outlined,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    final imageData = data;
    if (imageData != null && imageData.isNotEmpty) {
      try {
        return Image.memory(
          base64Decode(imageData),
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, _, _) => _placeholder(context),
        );
      } on FormatException {
        return _placeholder(context);
      }
    }
    return _placeholder(context);
  }

  Widget _placeholder(BuildContext context) => Container(
    width: width,
    height: height,
    color: Theme.of(context).colorScheme.surfaceContainerHighest,
    alignment: Alignment.center,
    child: Icon(
      placeholderIcon,
      size: 32,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    ),
  );
}

class PhotoPicker extends StatefulWidget {
  final String? photoData;
  final String label;
  final ValueChanged<String?> onChanged;

  const PhotoPicker({
    super.key,
    required this.photoData,
    required this.label,
    required this.onChanged,
  });

  @override
  State<PhotoPicker> createState() => _PhotoPickerState();
}

class _PhotoPickerState extends State<PhotoPicker> {
  final ImagePicker _picker = ImagePicker();
  bool _loading = false;

  Future<void> _pickPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih dari galeri'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Ambil foto'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;

    setState(() => _loading = true);
    try {
      final file = await _picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1600,
      );
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      widget.onChanged(PhotoFirestoreService.compressBytes(bytes));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal memilih foto: $error')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasPhoto = widget.photoData?.isNotEmpty ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            alignment: Alignment.bottomRight,
            children: [
              SizedBox(
                width: double.infinity,
                height: 190,
                child: PhotoImage(
                  data: widget.photoData,
                  width: double.infinity,
                  height: 190,
                  placeholderIcon: Icons.add_a_photo_outlined,
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: FilledButton.tonalIcon(
                  onPressed: _loading ? null : _pickPhoto,
                  icon: _loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          hasPhoto ? Icons.edit_outlined : Icons.add_a_photo,
                        ),
                  label: Text(hasPhoto ? 'Ganti foto' : 'Pilih foto'),
                ),
              ),
            ],
          ),
        ),
        if (hasPhoto)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _loading ? null : () => widget.onChanged(null),
              icon: const Icon(Icons.delete_outline),
              label: const Text('Hapus foto'),
            ),
          ),
      ],
    );
  }
}

// widgets/chat/file_attachment_widget.dart
import 'package:flutter/material.dart';
import 'dart:typed_data';

class FileAttachmentWidget extends StatefulWidget {
  final Function(Uint8List, String) onFileSelected;
  final bool isUploading;

  const FileAttachmentWidget({
    super.key,
    required this.onFileSelected,
    this.isUploading = false,
  });

  @override
  State<FileAttachmentWidget> createState() => _FileAttachmentWidgetState();
}

class _FileAttachmentWidgetState extends State<FileAttachmentWidget> {
  bool _isLoading = false;

  void _showAttachmentOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[400],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),

            // Options
            _buildOptionItem(
              icon: Icons.photo_library,
              title: 'Photo from Gallery',
              onTap: _pickImageFromGallery,
            ),
            _buildOptionItem(
              icon: Icons.camera_alt,
              title: 'Take Photo',
              onTap: _takePhoto,
            ),
            _buildOptionItem(
              icon: Icons.insert_drive_file,
              title: 'Document',
              onTap: _pickDocument,
            ),
            const SizedBox(height: 10),

            // Cancel button
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.grey,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text('Cancel'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(
          icon,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w500,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
      trailing: Icon(
        Icons.arrow_forward_ios,
        size: 16,
        color: Colors.grey[400],
      ),
      onTap: onTap,
    );
  }

  Future<void> _pickImageFromGallery() async {
    Navigator.pop(context); // Close the bottom sheet

    // TODO: Implement image picker from gallery
    // You'll need to add the image_picker package to pubspec.yaml
    /*
    Add to pubspec.yaml:
    image_picker: ^1.0.4

    Then implement:
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      final bytes = await image.readAsBytes();
      widget.onFileSelected(bytes, 'image_${DateTime.now().millisecondsSinceEpoch}.jpg');
    }
    */

    // Temporary implementation - replace with actual image picker
    _showNotImplementedSnackbar('Image picker from gallery');
  }

  Future<void> _takePhoto() async {
    Navigator.pop(context);

    // TODO: Implement camera
    /*
    final ImagePicker picker = ImagePicker();
    final XFile? photo = await picker.pickImage(source: ImageSource.camera);

    if (photo != null) {
      final bytes = await photo.readAsBytes();
      widget.onFileSelected(bytes, 'photo_${DateTime.now().millisecondsSinceEpoch}.jpg');
    }
    */

    _showNotImplementedSnackbar('Camera functionality');
  }

  Future<void> _pickDocument() async {
    Navigator.pop(context);

    // TODO: Implement document picker
    // You might want to use file_picker package for documents
    /*
    Add to pubspec.yaml:
    file_picker: ^5.4.1

    Then implement:
    FilePickerResult? result = await FilePicker.platform.pickFiles();

    if (result != null) {
      PlatformFile file = result.files.first;
      Uint8List? fileBytes = file.bytes;
      if (fileBytes != null) {
        widget.onFileSelected(fileBytes, file.name);
      }
    }
    */

    _showNotImplementedSnackbar('Document picker');
  }

  void _showNotImplementedSnackbar(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature will be implemented with the required packages'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: widget.isUploading ? null : _showAttachmentOptions,
      icon: Stack(
        children: [
          // Main icon
          Icon(
            Icons.attach_file,
            color: widget.isUploading
                ? Colors.grey
                : Theme.of(context).colorScheme.primary,
          ),

          // Loading indicator
          if (widget.isUploading)
            Positioned(
              right: 0,
              top: 0,
              child: Container(
                width: 12,
                height: 12,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  shape: BoxShape.circle,
                ),
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
            ),
        ],
      ),
      tooltip: 'Attach file',
    );
  }
}
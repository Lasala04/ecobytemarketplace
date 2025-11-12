import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:async'; // Add this import for Timer
import 'dart:typed_data'; // Add this import for Uint8List

class ChatMessageInput extends StatefulWidget {
  final String chatId;
  final Function(String) onSendMessage;
  final Function onTypingStart;
  final Function onTypingStop;
  final Function(Uint8List, String) onFileUpload; // Fixed: Uint8List not Unit8List
  final bool isEnabled;

  const ChatMessageInput({ // Fixed: Use super parameters
    super.key,
    required this.chatId,
    required this.onSendMessage,
    required this.onTypingStart,
    required this.onTypingStop,
    required this.onFileUpload,
    this.isEnabled = true,
  });

  @override
  State<ChatMessageInput> createState() => _ChatMessageInputState();
}

class _ChatMessageInputState extends State<ChatMessageInput> {
  final TextEditingController _textController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final ImagePicker _imagePicker = ImagePicker();

  bool _isTyping = false;
  bool _isUploading = false;
  Timer? _typingTimer;

  @override
  void initState() {
    super.initState();
    _textController.addListener(_handleTextChange);
    _focusNode.addListener(_handleFocusChange);
  }

  void _handleTextChange() {
    if (_textController.text.isNotEmpty && !_isTyping) {
      _isTyping = true;
      widget.onTypingStart();
    }

    // Reset typing timer
    _typingTimer?.cancel();
    _typingTimer = Timer(const Duration(seconds: 2), () {
      if (_isTyping) {
        _isTyping = false;
        widget.onTypingStop();
      }
    });
  }

  void _handleFocusChange() {
    if (!_focusNode.hasFocus && _isTyping) {
      _isTyping = false;
      widget.onTypingStop();
      _typingTimer?.cancel();
    }
  }

  void _sendMessage() {
    final text = _textController.text.trim();
    if (text.isEmpty || _isUploading || !widget.isEnabled) return;

    widget.onSendMessage(text);
    _textController.clear();

    // Stop typing when message is sent
    if (_isTyping) {
      _isTyping = false;
      widget.onTypingStop();
    }
    _typingTimer?.cancel();
  }

  Future<void> _pickImage() async {
    if (_isUploading || !widget.isEnabled) return;

    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1920,
        maxHeight: 1920,
      );

      if (image != null) {
        final bytes = await image.readAsBytes();
        await _uploadFile(Uint8List.fromList(bytes), image.name); // Fixed: Uint8List
      }
    } catch (e) {
      _showError('Failed to pick image: $e');
    }
  }

  Future<void> _pickFile() async {
    if (_isUploading || !widget.isEnabled) return;

    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        allowMultiple: false,
      );

      if (result != null && result.files.single.bytes != null) {
        final file = result.files.single;
        await _uploadFile(file.bytes!, file.name);
      }
    } catch (e) {
      _showError('Failed to pick file: $e');
    }
  }

  Future<void> _uploadFile(Uint8List fileBytes, String fileName) async { // Fixed: Uint8List
    setState(() {
      _isUploading = true;
    });

    try {
      await widget.onFileUpload(fileBytes, fileName);
    } catch (e) {
      _showError('Failed to upload file: $e');
    } finally {
      setState(() {
        _isUploading = false;
      });
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _showFilePickerModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => SafeArea(
        child: Container(
          margin: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: Theme.of(context).dividerColor,
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.attach_file, size: 24),
                    const SizedBox(width: 12),
                    Text(
                      'Attach File',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              // Options
              _buildFileOption(
                icon: Icons.photo_library,
                title: 'Photo from Gallery',
                subtitle: 'Upload an image',
                onTap: _pickImage,
              ),
              _buildFileOption(
                icon: Icons.insert_drive_file,
                title: 'Document',
                subtitle: 'Upload any file',
                onTap: _pickFile,
              ),
              _buildFileOption(
                icon: Icons.camera_alt,
                title: 'Take Photo',
                subtitle: 'Use camera',
                onTap: _takePhoto,
              ),

              // Cancel button
              Container(
                margin: const EdgeInsets.all(16),
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.onSurface,
                    side: BorderSide(
                      color: Theme.of(context).colorScheme.outline,
                    ),
                    minimumSize: const Size(double.infinity, 50),
                  ),
                  child: const Text('Cancel'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _takePhoto() async {
    if (_isUploading || !widget.isEnabled) return;

    try {
      final XFile? photo = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
        maxWidth: 1920,
        maxHeight: 1920,
      );

      if (photo != null) {
        final bytes = await photo.readAsBytes();
        await _uploadFile(Uint8List.fromList(bytes), photo.name); // Fixed: Uint8List
      }
    } catch (e) {
      _showError('Failed to take photo: $e');
    }
  }

  Widget _buildFileOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, size: 28),
      title: Text(title),
      subtitle: Text(subtitle),
      onTap: () {
        Navigator.pop(context);
        onTap();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasText = _textController.text.trim().isNotEmpty;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: Color.alphaBlend(
              colorScheme.outline.withOpacity(0.08),
              colorScheme.surface,
            ),
          ),
        ),
      ),
      child: Row(
        children: [
          // Attachment Button
          if (widget.isEnabled)
            Container(
              margin: const EdgeInsets.only(right: 8),
              child: IconButton(
                icon: _isUploading
                    ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      colorScheme.primary,
                    ),
                  ),
                )
                    : Icon(Icons.attach_file, color: colorScheme.primary),
                onPressed: _isUploading ? null : _showFilePickerModal,
                tooltip: 'Attach File',
              ),
            ),

          // Message Input Field
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest.withOpacity(0.64), // Updated
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: Color.alphaBlend(
                    colorScheme.outline.withOpacity(0.12),
                    colorScheme.surface,
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      focusNode: _focusNode,
                      enabled: widget.isEnabled && !_isUploading,
                      style: TextStyle(
                        color: colorScheme.onSurface,
                        fontSize: 16,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Type a message...',
                        hintStyle: TextStyle(
                          color: Color.alphaBlend(
                            colorScheme.onSurface.withOpacity(0.38),
                            colorScheme.surface,
                          ),
                          fontSize: 16,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                        filled: true,
                        fillColor: Colors.transparent,
                        isDense: true,
                      ),
                      maxLines: 5,
                      minLines: 1,
                      onSubmitted: (_) => _sendMessage(),
                      textInputAction: TextInputAction.send,
                    ),
                  ),

                  // Send Button
                  Container(
                    margin: const EdgeInsets.only(right: 8),
                    child: IconButton(
                      icon: _isUploading
                          ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            colorScheme.primary,
                          ),
                        ),
                      )
                          : Icon(
                        hasText ? Icons.send : Icons.mic,
                        color: hasText && widget.isEnabled
                            ? colorScheme.primary
                            : Color.alphaBlend(
                          colorScheme.onSurface.withOpacity(0.38),
                          colorScheme.surface,
                        ),
                      ),
                      onPressed: (hasText && widget.isEnabled && !_isUploading)
                          ? _sendMessage
                          : null,
                      tooltip: hasText ? 'Send Message' : 'Voice Message',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _textController.removeListener(_handleTextChange);
    _focusNode.removeListener(_handleFocusChange);
    _typingTimer?.cancel();
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }
}
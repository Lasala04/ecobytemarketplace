import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/chat_model.dart';

class MessageBubble extends StatelessWidget {
  final Message message;
  final bool isOwn;
  final Function(String)? onImageTap;

  const MessageBubble({
    Key? key,
    required this.message,
    required this.isOwn,
    this.onImageTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: isOwn ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isOwn) const SizedBox(width: 8),

          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
              decoration: BoxDecoration(
                color: isOwn
                    ? Colors.blue.shade700
                    : Colors.green.shade700,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: isOwn ? const Radius.circular(18) : const Radius.circular(4),
                  bottomRight: isOwn ? const Radius.circular(4) : const Radius.circular(18),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // File Attachments
                  if (message.attachments.isNotEmpty) ...[
                    _buildAttachments(context, colorScheme),
                    if (message.text.isNotEmpty) const SizedBox(height: 8),
                  ],

                  // Message Text
                  if (message.text.isNotEmpty)
                    Text(
                      message.text,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                      ),
                    ),

                  // Message Meta (Time + Status)
                  const SizedBox(height: 4),
                  _buildMessageMeta(colorScheme),
                ],
              ),
            ),
          ),

          if (isOwn) const SizedBox(width: 8),
        ],
      ),
    );
  }

  Widget _buildAttachments(BuildContext context, ColorScheme colorScheme) {
    // Ensure attachments list is not null and has items
    final attachments = message.attachments;
    if (attachments.isEmpty) return const SizedBox.shrink();

    return Column(
      children: attachments.map((attachment) {
        // Skip if fileUrl is empty
        if (attachment.fileUrl.isEmpty) return const SizedBox.shrink();

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          child: _isImageFile(attachment.fileType)
              ? _buildImageAttachment(attachment, colorScheme)
              : _buildFileAttachment(context, attachment, colorScheme),
        );
      }).toList(),
    );
  }

  // Helper method to detect image files
  bool _isImageFile(String fileType) {
    return fileType.toLowerCase() == 'image' ||
        fileType.toLowerCase().contains('image') ||
        fileType.toLowerCase().contains('jpg') ||
        fileType.toLowerCase().contains('jpeg') ||
        fileType.toLowerCase().contains('png') ||
        fileType.toLowerCase().contains('gif') ||
        fileType.toLowerCase().contains('webp');
  }

  Widget _buildImageAttachment(MessageAttachment attachment, ColorScheme colorScheme) {
    return GestureDetector(
      onTap: () => onImageTap?.call(attachment.fileUrl),
      child: Container(
        constraints: const BoxConstraints(
          maxWidth: 200,
          maxHeight: 200,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.white.withOpacity(0.3),
            width: 1,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: CachedNetworkImage(
            imageUrl: attachment.fileUrl,
            fit: BoxFit.cover,
            placeholder: (context, url) => Container(
              width: 200,
              height: 200,
              color: colorScheme.primary.withOpacity(0.1),
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            ),
            errorWidget: (context, url, error) => Container(
              width: 200,
              height: 200,
              color: colorScheme.primary.withOpacity(0.1),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error, color: Colors.white, size: 40),
                  const SizedBox(height: 8),
                  Text(
                    'Failed to load image',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFileAttachment(BuildContext context, MessageAttachment attachment, ColorScheme colorScheme) {
    return GestureDetector(
      onTap: () {
        _showFileOptions(context, attachment);
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.white.withOpacity(0.2),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _getFileIcon(attachment.fileType),
              color: Colors.white,
              size: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    attachment.fileName.isNotEmpty ? attachment.fileName : 'File',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (attachment.fileSize > 0)
                    Text(
                      _formatFileSize(attachment.fileSize),
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 12,
                      ),
                    ),
                  if (attachment.fileSize == 0)
                    Text(
                      'Unknown size',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.download,
              color: Colors.white.withOpacity(0.7),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageMeta(ColorScheme colorScheme) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        // Message Time
        Text(
          _formatMessageTime(message.timestamp),
          style: TextStyle(
            color: Colors.white.withOpacity(0.7),
            fontSize: 11,
          ),
        ),

        // Read Receipt Status (only for own messages)
        if (isOwn) ...[
          const SizedBox(width: 6),
          _buildReadReceiptStatus(),
        ],
      ],
    );
  }

  Widget _buildReadReceiptStatus() {
    // Determine status based on read_at timestamp
    String statusIcon;
    String statusTooltip;

    if (message.readAt != null) {
      statusIcon = '👁️';
      statusTooltip = 'Read ${_formatMessageTime(message.readAt!)}';
    } else if (message.timestamp != null) {
      statusIcon = '✓✓';
      statusTooltip = 'Delivered';
    } else {
      statusIcon = '✓';
      statusTooltip = 'Sent';
    }

    return Tooltip(
      message: statusTooltip,
      child: Text(
        statusIcon,
        style: const TextStyle(fontSize: 12),
      ),
    );
  }

  void _showFileOptions(BuildContext context, MessageAttachment attachment) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.download),
              title: const Text('Download File'),
              onTap: () {
                Navigator.pop(context);
                _downloadFile(attachment);
              },
            ),
            ListTile(
              leading: const Icon(Icons.share),
              title: const Text('Share File'),
              onTap: () {
                Navigator.pop(context);
                _shareFile(attachment);
              },
            ),
            ListTile(
              leading: const Icon(Icons.close),
              title: const Text('Cancel'),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  void _downloadFile(MessageAttachment attachment) {
    // TODO: Implement file download
    print('Downloading file: ${attachment.fileUrl}');
  }

  void _shareFile(MessageAttachment attachment) {
    // TODO: Implement file sharing
    print('Sharing file: ${attachment.fileUrl}');
  }

  IconData _getFileIcon(String fileType) {
    if (fileType.contains('pdf')) return Icons.picture_as_pdf;
    if (fileType.contains('word') || fileType.contains('document')) {
      return Icons.description;
    }
    if (fileType.contains('sheet') || fileType.contains('excel')) {
      return Icons.table_chart;
    }
    if (fileType.contains('zip') || fileType.contains('rar')) {
      return Icons.folder_zip;
    }
    return Icons.insert_drive_file;
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1048576) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / 1048576).toStringAsFixed(1)} MB';
  }

  String _formatMessageTime(DateTime timestamp) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final messageDay = DateTime(timestamp.year, timestamp.month, timestamp.day);

    if (messageDay == today) {
      return '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}';
    } else if (messageDay == today.subtract(const Duration(days: 1))) {
      return 'Yesterday ${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}';
    } else {
      return '${timestamp.month}/${timestamp.day} ${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}';
    }
  }
}
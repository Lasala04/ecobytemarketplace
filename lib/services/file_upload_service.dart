import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:path/path.dart' as path;
import 'dart:math';
import 'dart:typed_data'; // Add this import for Uint8List

class FileUploadService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // Upload file to Supabase storage for chat - FIXED: Use Uint8List
  Future<String> uploadChatFile(String chatId, Uint8List fileBytes, String fileName) async {
    try {
      print('🟡 Starting file upload: $fileName for chat: $chatId');

      // Validate file size (10MB limit)
      if (fileBytes.length > 10 * 1024 * 1024) {
        throw Exception('File size exceeds 10MB limit');
      }

      // Generate unique file name to avoid conflicts
      final fileExtension = path.extension(fileName).toLowerCase();
      final uniqueFileName = '${DateTime.now().millisecondsSinceEpoch}_${_generateRandomString(8)}$fileExtension';
      final storagePath = 'chat-files/$chatId/$uniqueFileName';

      print('🟡 Uploading to storage path: $storagePath');

      // Upload file to Supabase storage - FIXED: Now using Uint8List
      await _supabase.storage
          .from('chat-files')
          .uploadBinary(storagePath, fileBytes);

      // Get public URL for the uploaded file
      final publicUrl = _supabase.storage
          .from('chat-files')
          .getPublicUrl(storagePath);

      print('✅ File uploaded successfully: $publicUrl');

      return publicUrl;
    } catch (e, stackTrace) {
      print('❌ File upload error: $e');
      print('❌ Stack trace: $stackTrace');
      rethrow;
    }
  }

  // Upload multiple files at once
  Future<List<String>> uploadMultipleChatFiles(
      String chatId,
      List<FileUpload> files
      ) async {
    try {
      final uploadFutures = files.map(
              (file) => uploadChatFile(chatId, file.bytes, file.fileName)
      ).toList();

      final urls = await Future.wait(uploadFutures);
      print('✅ Successfully uploaded ${urls.length} files');

      return urls;
    } catch (e) {
      print('❌ Multiple file upload error: $e');
      rethrow;
    }
  }

  // Delete file from storage
  Future<void> deleteChatFile(String fileUrl) async {
    try {
      // Extract file path from URL
      final filePath = _extractFilePathFromUrl(fileUrl);
      if (filePath == null) {
        throw Exception('Invalid file URL: $fileUrl');
      }

      print('🟡 Deleting file: $filePath');

      await _supabase.storage
          .from('chat-files')
          .remove([filePath]);

      print('✅ File deleted successfully: $filePath');
    } catch (e) {
      print('❌ File deletion error: $e');
      rethrow;
    }
  }

  // Get file info (size, type, etc.)
  Future<FileInfo> getFileInfo(String fileUrl) async {
    try {
      final filePath = _extractFilePathFromUrl(fileUrl);
      if (filePath == null) {
        throw Exception('Invalid file URL: $fileUrl');
      }

      final fileBytes = await _supabase.storage
          .from('chat-files')
          .download(filePath);

      return FileInfo(
        url: fileUrl,
        fileName: path.basename(filePath),
        fileSize: fileBytes.length,
        fileType: _getFileType(path.extension(filePath)),
        uploadedAt: DateTime.now(),
      );
    } catch (e) {
      print('❌ File info fetch error: $e');
      rethrow;
    }
  }

  // Check if storage bucket exists and create if not
  Future<void> ensureStorageBucket() async {
    try {
      // Try to list files to check if bucket exists
      await _supabase.storage.from('chat-files').list();
      print('✅ Chat files bucket exists');
    } catch (e) {
      print('🟡 Chat files bucket might not exist: $e');
      // Note: Buckets need to be created in Supabase dashboard
    }
  }

  // Get file type from extension
  String _getFileType(String fileExtension) {
    final ext = fileExtension.toLowerCase();

    // Image types
    if (['.jpg', '.jpeg', '.png', '.gif', '.webp', '.bmp'].contains(ext)) {
      return 'image/${ext.replaceFirst('.', '')}';
    }

    // Document types
    if (['.pdf'].contains(ext)) return 'application/pdf';
    if (['.doc', '.docx'].contains(ext)) return 'application/msword';
    if (['.xls', '.xlsx'].contains(ext)) return 'application/vnd.ms-excel';
    if (['.ppt', '.pptx'].contains(ext)) return 'application/vnd.ms-powerpoint';
    if (['.txt'].contains(ext)) return 'text/plain';

    // Archive types
    if (['.zip', '.rar', '.7z'].contains(ext)) return 'application/zip';

    // Default
    return 'application/octet-stream';
  }

  // Extract file path from Supabase storage URL
  String? _extractFilePathFromUrl(String fileUrl) {
    try {
      final uri = Uri.parse(fileUrl);
      final pathSegments = uri.pathSegments;

      // Supabase storage URLs typically have the format:
      // https://[project-ref].supabase.co/storage/v1/object/public/[bucket-name]/[file-path]
      final bucketIndex = pathSegments.indexOf('public') + 1;
      if (bucketIndex > 0 && bucketIndex < pathSegments.length) {
        return pathSegments.sublist(bucketIndex + 1).join('/');
      }

      return null;
    } catch (e) {
      return null;
    }
  }

  // Generate random string for unique file names
  String _generateRandomString(int length) {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final random = Random();
    return String.fromCharCodes(
      Iterable.generate(
        length,
            (_) => chars.codeUnitAt(random.nextInt(chars.length)),
      ),
    );
  }

  // Validate file before upload - FIXED: Use Uint8List
  FileValidationResult validateFile(Uint8List fileBytes, String fileName) {
    // Check file size (10MB limit)
    if (fileBytes.length > 10 * 1024 * 1024) {
      return FileValidationResult(
        isValid: false,
        error: 'File size exceeds 10MB limit',
      );
    }

    // Check file extension
    final fileExtension = path.extension(fileName).toLowerCase();
    final allowedExtensions = [
      '.jpg', '.jpeg', '.png', '.gif', '.webp', '.bmp', // Images
      '.pdf', '.doc', '.docx', '.xls', '.xlsx', '.ppt', '.pptx', '.txt', // Documents
      '.zip', '.rar', // Archives
    ];

    if (!allowedExtensions.contains(fileExtension)) {
      return FileValidationResult(
        isValid: false,
        error: 'File type not allowed',
      );
    }

    return FileValidationResult(isValid: true);
  }

  // Get storage usage for a chat (optional feature) - FIXED: Handle nullable metadata
  Future<int> getChatStorageUsage(String chatId) async {
    try {
      final files = await _supabase.storage
          .from('chat-files')
          .list(path: 'chat-files/$chatId');

      int totalSize = 0;
      for (final file in files) {
        // FIXED: Handle nullable metadata safely
        final metadata = file.metadata;
        if (metadata != null && metadata.containsKey('size')) {
          final size = metadata['size'];
          if (size is int) {
            totalSize += size;
          } else if (size is num) {
            totalSize += size.toInt();
          }
        }
      }

      return totalSize;
    } catch (e) {
      print('❌ Storage usage check error: $e');
      return 0;
    }
  }

  // Helper method to convert List<int> to Uint8List
  static Uint8List listToUint8List(List<int> list) {
    return Uint8List.fromList(list);
  }
}

// Supporting data classes - FIXED: Use Uint8List instead of List<int>
class FileUpload {
  final Uint8List bytes;
  final String fileName;
  final String? mimeType;

  FileUpload({
    required this.bytes,
    required this.fileName,
    this.mimeType,
  });

  // Helper constructor to convert from List<int>
  factory FileUpload.fromList(List<int> bytes, String fileName, {String? mimeType}) {
    return FileUpload(
      bytes: Uint8List.fromList(bytes),
      fileName: fileName,
      mimeType: mimeType,
    );
  }
}

class FileInfo {
  final String url;
  final String fileName;
  final int fileSize;
  final String fileType;
  final DateTime uploadedAt;

  FileInfo({
    required this.url,
    required this.fileName,
    required this.fileSize,
    required this.fileType,
    required this.uploadedAt,
  });

  String get formattedSize {
    if (fileSize < 1024) return '$fileSize B';
    if (fileSize < 1048576) return '${(fileSize / 1024).toStringAsFixed(1)} KB';
    return '${(fileSize / 1048576).toStringAsFixed(1)} MB';
  }

  bool get isImage => fileType.startsWith('image/');
  bool get isDocument => !fileType.startsWith('image/');
}

class FileValidationResult {
  final bool isValid;
  final String? error;

  FileValidationResult({
    required this.isValid,
    this.error,
  });
}

// Utility class for common file operations
class FileUtils {
  static String getFileExtension(String fileName) {
    return path.extension(fileName).toLowerCase();
  }

  static String getFileNameWithoutExtension(String fileName) {
    return path.basenameWithoutExtension(fileName);
  }

  static String formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1048576) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / 1048576).toStringAsFixed(1)} MB';
  }

  static bool isImageFile(String fileName) {
    final ext = getFileExtension(fileName);
    return ['.jpg', '.jpeg', '.png', '.gif', '.webp', '.bmp'].contains(ext);
  }

  static bool isDocumentFile(String fileName) {
    final ext = getFileExtension(fileName);
    return ['.pdf', '.doc', '.docx', '.xls', '.xlsx', '.ppt', '.pptx', '.txt'].contains(ext);
  }

  // Helper to convert List<int> to Uint8List
  static Uint8List toUint8List(List<int> list) {
    return Uint8List.fromList(list);
  }
}
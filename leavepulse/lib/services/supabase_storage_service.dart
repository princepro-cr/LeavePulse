import 'dart:io';
import 'dart:typed_data';
import 'dart:math' as math;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:file_picker/file_picker.dart';
import '../config/supabase_config.dart';

// Conditional imports for platform-specific downloaders
import 'platform_utils/file_downloader_stub.dart'
  if (dart.library.html) 'platform_utils/file_downloader_web.dart'
  if (dart.library.io) 'platform_utils/file_downloader_mobile.dart';

class SupabaseStorageService {
  static final SupabaseClient _supabase = SupabaseConfig.client;

  /// Enhanced upload with timeout and better error handling
  /// Enhanced upload with mobile file handling
static Future<Map<String, dynamic>> uploadAttachment({
  required PlatformFile file,
  required String employeeId,
  required String leaveRequestId,
}) async {
  try {
    print('📤 Starting Supabase upload for: ${file.name}');
    print('👤 Employee ID: $employeeId');
    print('📋 Request ID: $leaveRequestId');
    print('📱 Platform: ${Platform.operatingSystem}');

    // Validate file - handle mobile file reading
    Uint8List? fileBytes = file.bytes;
    
    if (fileBytes == null || fileBytes.isEmpty) {
      print('⚠️ File bytes are null/empty, trying to read from path...');
      
      if (file.path == null) {
        throw Exception('File data is missing - no bytes or path available');
      }
      
      // For mobile, read the file from the path
      try {
        final fileFromPath = File(file.path!);
        if (await fileFromPath.exists()) {
          fileBytes = await fileFromPath.readAsBytes();
          print('✅ Successfully read file from path: ${fileBytes.length} bytes');
        } else {
          throw Exception('File not found at path: ${file.path}');
        }
      } catch (e) {
        print('❌ Error reading file from path: $e');
        throw Exception('Cannot read file from path: $e');
      }
    }

    // ignore: unnecessary_null_comparison
    if (fileBytes == null || fileBytes.isEmpty) {
      throw Exception('File is empty or corrupted after reading');
    }

    if (fileBytes.length > 10 * 1024 * 1024) { // 10MB limit
      throw Exception('File size exceeds 10MB limit');
    }

    // Generate unique file path
    final fileExtension = _getFileExtension(file.name) ?? 'file';
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final safeFileName = file.name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final fileName = '${timestamp}_${leaveRequestId}_$safeFileName';
    final filePath = '$employeeId/$fileName';

    print('📁 File path: $filePath');
    print('📊 File size: ${fileBytes.length} bytes');
    print('🔤 File extension: $fileExtension');

    // Test Supabase connection first
    try {
      await _supabase.storage.from(SupabaseConfig.attachmentsBucket).list();
      print('✅ Supabase connection test passed');
    } catch (e) {
      print('❌ Supabase connection test failed: $e');
      throw Exception('Cannot connect to storage service. Please check your internet connection.');
    }

    // Upload file to Supabase Storage with timeout
    print('⬆️ Starting file upload...');
    
    final uploadFuture = _supabase.storage
        .from(SupabaseConfig.attachmentsBucket)
        .uploadBinary(
          filePath,
          fileBytes,
          fileOptions: FileOptions(
            upsert: false,
            contentType: _getMimeType(fileExtension),
          ),
        );

    // Add timeout to prevent hanging
    // ignore: unused_local_variable
    final uploadResponse = await uploadFuture.timeout(
      Duration(seconds: 30),
      onTimeout: () {
        throw Exception('Upload timeout after 30 seconds. Please try again.');
      },
    );

 
    // Get public URL for the uploaded file
    final publicUrl = _supabase.storage
        .from(SupabaseConfig.attachmentsBucket)
        .getPublicUrl(filePath);

    print('🔗 Public URL: $publicUrl');

    return {
      'success': true,
      'filePath': filePath,
      'fileName': file.name,
      'fileSize': fileBytes.length,
      'publicUrl': publicUrl,
      'uploadedAt': DateTime.now().toIso8601String(),
      'fileExtension': fileExtension,
    };
  } catch (e) {
    print('❌ Supabase upload error: $e');
    
    // More specific error messages
    String errorMessage;
    if (e.toString().contains('timeout')) {
      errorMessage = 'Upload timeout. Please check your internet connection and try again.';
    } else if (e.toString().contains('JWT')) {
      errorMessage = 'Authentication error. Please check your Supabase configuration.';
    } else if (e.toString().contains('network') || e.toString().contains('SocketException')) {
      errorMessage = 'Network error. Please check your internet connection.';
    } else if (e.toString().contains('bucket') || e.toString().contains('storage')) {
      errorMessage = 'Storage service error. Please contact administrator.';
    } else if (e.toString().contains('File data is missing')) {
      errorMessage = 'Cannot read the selected file. Please try choosing a different file.';
    } else {
      errorMessage = 'Upload failed: ${e.toString()}';
    }
    
    return {
      'success': false,
      'error': errorMessage,
      'filePath': null,
      'fileName': file.name,
      'fileSize': file.size,
    };
  }
}

  /// Enhanced download with platform-specific handling
  static Future<void> downloadAndOpenFile(String filePath, String fileName) async {
    String publicUrl = '';
    
    try {
      print('📥 Starting universal download for: $fileName');
      print('🗂️ File path: $filePath');
      
      // Get public URL
      publicUrl = getDownloadUrl(filePath);
      print('🔗 Public URL: $publicUrl');
      
      // Validate URL
      if (publicUrl.isEmpty) {
        throw Exception('Invalid file URL');
      }
      
      // Use platform-specific downloader
      await FileDownloader.downloadFile(publicUrl, fileName);
      
      print('✅ File download completed successfully');
    } catch (e) {
      print('❌ Universal download error: $e');
      
      // Enhanced error messages
      String errorMessage;
      final errorStr = e.toString();
      
      if (errorStr.contains('permission')) {
        errorMessage = 'Storage permission denied. Please grant storage permissions to download files.';
      } else if (errorStr.contains('HTTP')) {
        errorMessage = 'Network error (${errorStr.contains('404') ? 'File not found' : 'Connection failed'}). Please check your internet connection.';
      } else if (errorStr.contains('timeout')) {
        errorMessage = 'Download timeout. Please try again.';
      } else if (errorStr.contains('storage') || errorStr.contains('bucket')) {
        errorMessage = 'Storage service error. The file might not exist or you may not have access.';
      } else if (errorStr.contains('No app found')) {
        errorMessage = e.toString(); // Keep the original message for app not found
      } else {
        errorMessage = 'Download failed: ${e.toString()}';
      }
      
      throw Exception(errorMessage);
    }
  }

  /// Simple method to get download URL
  static String getDownloadUrl(String filePath) {
    try {
      return _supabase.storage
          .from(SupabaseConfig.attachmentsBucket)
          .getPublicUrl(filePath);
    } catch (e) {
      print('❌ Error getting download URL: $e');
      return '';
    }
  }

  /// Download file bytes
  static Future<Uint8List?> downloadAttachmentBytes(String filePath) async {
    try {
      print('📥 Downloading bytes from Supabase: $filePath');

      final response = await _supabase.storage
          .from(SupabaseConfig.attachmentsBucket)
          .download(filePath)
          .timeout(Duration(seconds: 30));

      print('✅ File bytes downloaded: ${response.length} bytes');
      return response;
    } catch (e) {
      print('❌ Supabase bytes download error: $e');
      return null;
    }
  }

  /// Check if file exists
  static Future<bool> fileExists(String filePath) async {
    try {
      final files = await _supabase.storage
          .from(SupabaseConfig.attachmentsBucket)
          .list(path: filePath);
      
      return files.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  /// Delete file from storage
  static Future<bool> deleteFile(String filePath) async {
    try {
      await _supabase.storage
          .from(SupabaseConfig.attachmentsBucket)
          .remove([filePath]);
      
      print('✅ File deleted: $filePath');
      return true;
    } catch (e) {
      print('❌ Error deleting file: $e');
      return false;
    }
  }

  /// Test connection and permissions
  static Future<bool> testConnection() async {
    try {
      await _supabase.storage
          .from(SupabaseConfig.attachmentsBucket)
          .list()
          .timeout(Duration(seconds: 10));
      return true;
    } catch (e) {
      print('❌ Supabase connection test failed: $e');
      return false;
    }
  }

  /// Helper methods
  static String? _getFileExtension(String fileName) {
    try {
      return fileName.split('.').last.toLowerCase();
    } catch (e) {
      return null;
    }
  }

  static String? _getMimeType(String extension) {
    final mimeTypes = {
      'pdf': 'application/pdf',
      'doc': 'application/msword',
      'docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'png': 'image/png',
      'txt': 'text/plain',
    };
    return mimeTypes[extension] ?? 'application/octet-stream';
  }

  static String getFileSizeReadable(int bytes) {
    if (bytes <= 0) return "0 B";
    const suffixes = ["B", "KB", "MB", "GB"];
    var i = (math.log(bytes) / math.log(1024)).floor();
    return '${(bytes / math.pow(1024, i)).toStringAsFixed(2)} ${suffixes[i]}';
  }
}
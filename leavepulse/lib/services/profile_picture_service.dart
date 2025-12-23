// services/profile_picture_service.dart
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';

class ProfilePictureService {
  static final SupabaseClient _supabase = SupabaseConfig.client;
  static const String _avatarsBucket = 'profile-avatars';

  /// Upload profile picture
  static Future<Map<String, dynamic>> uploadProfilePicture({
    required String employeeId,
    required File imageFile,
  }) async {
    try {
      print('📤 Starting profile picture upload for: $employeeId');

      // Test if bucket exists and we have permissions
      try {
        await _supabase.storage.from(_avatarsBucket).list();
        print('✅ Bucket access confirmed');
      } catch (e) {
        print('❌ Bucket access failed: $e');
        throw Exception('Cannot access storage bucket. Please check permissions.');
      }

      // Read file bytes
      final fileBytes = await imageFile.readAsBytes();
      if (fileBytes.isEmpty) {
        throw Exception('Image file is empty');
      }

      if (fileBytes.length > 5 * 1024 * 1024) {
        throw Exception('Image size exceeds 5MB limit');
      }

      // Use the same mapping logic as attachments
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileExtension = _getImageExtension(imageFile.path);
      final fileName = 'avatar_$timestamp.$fileExtension';
      final filePath = '$employeeId/$fileName';

      print('📁 Profile picture path: $filePath');
      print('📊 File size: ${fileBytes.length} bytes');

      // Upload to Supabase Storage
      final uploadResponse = await _supabase.storage
          .from(_avatarsBucket)
          .uploadBinary(
            filePath,
            fileBytes,
            fileOptions: FileOptions(
              upsert: true,
              contentType: _getMimeType(fileExtension),
            ),
          )
          .timeout(const Duration(seconds: 30));

      print('✅ Profile picture uploaded successfully');

      // Get public URL
      final publicUrl = _supabase.storage
          .from(_avatarsBucket)
          .getPublicUrl(filePath);

      print('🔗 Public URL: $publicUrl');

      return {
        'success': true,
        'avatarUrl': publicUrl,
        'filePath': filePath,
        'fileName': fileName,
      };
    } catch (e) {
      print('❌ Profile picture upload error: $e');
      
      String errorMessage;
      if (e.toString().contains('row-level security policy') || 
          e.toString().contains('403') ||
          e.toString().contains('Unauthorized')) {
        errorMessage = 'Storage permission denied. The RLS policies need to be fixed.';
      } else if (e.toString().contains('bucket') || e.toString().contains('not found')) {
        errorMessage = 'Storage bucket not found. Please create the "profile-avatars" bucket.';
      } else {
        errorMessage = 'Upload failed: ${e.toString()}';
      }
      
      return {
        'success': false,
        'error': errorMessage,
      };
    }
  }

  /// Get profile picture URL
  static Future<String?> getProfilePictureUrl(String employeeId) async {
    try {
      // Try to list files in employee's folder
      final files = await _supabase.storage
          .from(_avatarsBucket)
          .list(path: employeeId);

      // Find the latest avatar file
      final avatarFiles = files.where((file) => file.name.startsWith('avatar_')).toList();
      
      if (avatarFiles.isNotEmpty) {
        // Sort by name (timestamp) to get the latest
        avatarFiles.sort((a, b) => b.name.compareTo(a.name));
        final latestAvatar = avatarFiles.first;
        
        return _supabase.storage
            .from(_avatarsBucket)
            .getPublicUrl('$employeeId/${latestAvatar.name}');
      }
      return null;
    } catch (e) {
      print('❌ Error getting profile picture: $e');
      return null;
    }
  }

  /// Delete profile picture
  static Future<bool> deleteProfilePicture(String employeeId) async {
    try {
      final files = await _supabase.storage
          .from(_avatarsBucket)
          .list(path: employeeId);

      final avatarFiles = files.where((file) => file.name.startsWith('avatar_'));
      
      final filePaths = avatarFiles.map((file) => '$employeeId/${file.name}').toList();
      
      if (filePaths.isNotEmpty) {
        await _supabase.storage
            .from(_avatarsBucket)
            .remove(filePaths);
      }

      print('✅ Profile picture deleted successfully');
      return true;
    } catch (e) {
      print('❌ Error deleting profile picture: $e');
      return false;
    }
  }

  /// Helper methods
  static String _getImageExtension(String path) {
    return path.split('.').last.toLowerCase();
  }

  static String _getMimeType(String extension) {
    final mimeTypes = {
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'png': 'image/png',
      'gif': 'image/gif',
      'webp': 'image/webp',
    };
    return mimeTypes[extension] ?? 'image/jpeg';
  }
}
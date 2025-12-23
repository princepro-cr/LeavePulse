import 'dart:io';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
 // ignore: unused_import
 import 'package:flutter/services.dart';

class FileDownloader {
  static Future<void> downloadFile(String url, String fileName) async {
    try {
      print('📱 Mobile download starting for: $fileName');
      print('🔗 URL: $url');

      // Handle permissions for different platforms
      if (Platform.isAndroid) {
        // For Android, request storage permission
        final status = await Permission.storage.status;
        if (!status.isGranted) {
          print('📋 Requesting storage permission...');
          final permissionResult = await Permission.storage.request();
          
          if (!permissionResult.isGranted) {
            // If permission denied, try using downloads directory instead
            print('⚠️ Storage permission denied, trying alternative approach...');
            await _downloadToDownloadsDirectory(url, fileName);
            return;
          }
        }
      } else if (Platform.isIOS) {
        // For iOS, no storage permission needed, but we need to check if we can access directories
        print('📱 iOS device - no storage permission required');
      }

      // Try to download to temporary directory first (always accessible)
      await _downloadToTemporaryDirectory(url, fileName);
      
    } catch (e) {
      print('❌ Mobile download error: $e');
      rethrow;
    }
  }

  /// Download to temporary directory (always accessible without permissions)
  static Future<void> _downloadToTemporaryDirectory(String url, String fileName) async {
    try {
      print('📁 Downloading to temporary directory...');
      
      // Get temporary directory (always accessible)
      final directory = await getTemporaryDirectory();
      final filePath = '${directory.path}/$fileName';
      final file = File(filePath);

      print('📂 Temporary file path: $filePath');

      // Download the file
      final httpClient = HttpClient();
      final request = await httpClient.getUrl(Uri.parse(url));
      final response = await request.close();
      
      if (response.statusCode != 200) {
        throw Exception('Download failed: HTTP ${response.statusCode}');
      }

      // Write to file
      final bytes = await response.fold<List<int>>(
        <int>[], 
        (previous, element) => previous..addAll(element)
      );
      
      await file.writeAsBytes(bytes, flush: true);
      
      print('✅ File downloaded to temporary directory: ${bytes.length} bytes');

      // Try to open the file
      final openResult = await OpenFile.open(filePath);
      
      print('📂 Open file result: ${openResult.type} - ${openResult.message}');
      
      if (openResult.type != ResultType.done) {
        if (openResult.message?.contains('No app found') == true) {
          throw Exception('No app found to open this file type. File saved to: $filePath');
        } else {
          // File was downloaded but couldn't be opened automatically
          // This is still a success since the file is downloaded
          print('⚠️ File downloaded but could not be opened automatically: ${openResult.message}');
          print('📁 File is available at: $filePath');
          
          // Show a success message since the file is downloaded
          // The user can manually open it from the file manager
          return;
        }
      }

      print('✅ File downloaded and opened successfully: $filePath');
      
    } catch (e) {
      print('❌ Temporary directory download failed: $e');
      rethrow;
    }
  }

  /// Alternative method for Android Downloads directory (requires permission)
  static Future<void> _downloadToDownloadsDirectory(String url, String fileName) async {
    try {
      if (!Platform.isAndroid) {
        throw Exception('Downloads directory only available on Android');
      }

      print('📁 Trying to download to Downloads directory...');
      
      // For Android, try to get the Downloads directory
      Directory? downloadsDir;
      
      try {
        // Method 1: Try to get Downloads directory using path_provider
        if (Platform.isAndroid) {
          downloadsDir = Directory('/storage/emulated/0/Download');
          if (!await downloadsDir.exists()) {
            downloadsDir = await getExternalStorageDirectory();
          }
        }
      } catch (e) {
        print('⚠️ Could not access Downloads directory: $e');
      }

      if (downloadsDir == null || !await downloadsDir.exists()) {
        throw Exception('Could not access Downloads directory. Please grant storage permission.');
      }

      final filePath = '${downloadsDir.path}/$fileName';
      final file = File(filePath);

      print('📂 Downloads file path: $filePath');

      // Download the file
      final httpClient = HttpClient();
      final request = await httpClient.getUrl(Uri.parse(url));
      final response = await request.close();
      
      if (response.statusCode != 200) {
        throw Exception('Download failed: HTTP ${response.statusCode}');
      }

      // Write to file
      final bytes = await response.fold<List<int>>(
        <int>[], 
        (previous, element) => previous..addAll(element)
      );
      
      await file.writeAsBytes(bytes, flush: true);
      
      print('✅ File downloaded to Downloads directory: ${bytes.length} bytes');

      // Try to open the file
      final openResult = await OpenFile.open(filePath);
      
      if (openResult.type != ResultType.done) {
        print('⚠️ File downloaded to Downloads but could not open: ${openResult.message}');
        print('📁 File available at: $filePath');
        return; // Still success - file is downloaded
      }

      print('✅ File downloaded and opened successfully: $filePath');
      
    } catch (e) {
      print('❌ Downloads directory download failed: $e');
      // Fall back to temporary directory
      await _downloadToTemporaryDirectory(url, fileName);
    }
  }
}
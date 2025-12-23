import 'dart:html' as html;

class FileDownloader {
  static Future<void> downloadFile(String url, String fileName) async {
    try {
      print('🌐 Web download starting for: $fileName');
      print('🔗 URL: $url');

      // For web, create a download link and trigger click
      final anchor = html.AnchorElement(href: url)
        ..target = '_blank'
        ..download = fileName;
      
      html.document.body?.append(anchor);
      anchor.click();
      anchor.remove();
      
      print('✅ Web download triggered for: $fileName');
      
      // Wait a bit to ensure download starts
      await Future.delayed(Duration(milliseconds: 500));
    } catch (e) {
      print('❌ Web download error: $e');
      rethrow;
    }
  }
}
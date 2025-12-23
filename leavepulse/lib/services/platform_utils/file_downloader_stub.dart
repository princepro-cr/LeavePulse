// services/file_downloader_stub.dart
class FileDownloader {
  static Future<void> downloadFile(String url, String fileName) async {
    throw UnsupportedError('File download not supported on this platform');
  }
}
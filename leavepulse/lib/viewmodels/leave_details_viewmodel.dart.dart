import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:leavepulse/models/leave_request.dart';
  import 'package:leavepulse/services/supabase_storage_service.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';

class LeaveDetailsViewModel with ChangeNotifier {
  LeaveRequest _request;
  bool _isDownloading = false;
  bool _isExporting = false;

  LeaveDetailsViewModel(this._request);

  // Getters
  LeaveRequest get request => _request;
  bool get isDownloading => _isDownloading;
  bool get isExporting => _isExporting;

  // Setters
  void setDownloading(bool value) {
    _isDownloading = value;
    notifyListeners();
  }

  void setExporting(bool value) {
    _isExporting = value;
    notifyListeners();
  }

  // Business Logic Methods
  Future<void> downloadAttachmentFromSupabase(LeaveRequest request) async {
    if (!request.hasSupabaseAttachment || request.attachmentPath == null) {
      _showError('No valid attachment found to download');
      return;
    }

    _isDownloading = true;
    notifyListeners();

    try {
      print('📥 Starting download for: ${request.attachmentName}');
      
      await SupabaseStorageService.downloadAndOpenFile(
        request.attachmentPath!, 
        request.attachmentName ?? 'document',
      );

      _showSuccess('${request.attachmentName} downloaded successfully!');
    } catch (e) {
      print('❌ Error downloading file: $e');
      _showError('Download failed: ${e.toString()}');
    } finally {
      _isDownloading = false;
      notifyListeners();
    }
  }

  Future<void> downloadAsText(LeaveRequest request) async {
    _isExporting = true;
    notifyListeners();

    try {
      final String content = _generateTextContent(request);
      
      final directory = await getTemporaryDirectory();
      final file = File('${directory.path}/Leave_Details_${request.id}.txt');
      await file.writeAsString(content);
      
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Leave Request Details - ${request.employeeName}',
        subject: 'Leave Request Details',
      );
      
      _showSuccess('Leave details exported successfully!');
    } catch (e) {
      print('❌ Error exporting details: $e');
      _showError('Export failed: ${e.toString()}');
    } finally {
      _isExporting = false;
      notifyListeners();
    }
  }

  Future<void> shareDetails(LeaveRequest request) async {
    try {
      final String content = _generateTextContent(request);
      
      await Share.share(
        content,
        subject: 'Leave Request Details - ${request.employeeName}',
      );
    } catch (e) {
      print('❌ Error sharing details: $e');
      _showError('Share failed: ${e.toString()}');
    }
  }

  void refreshRequest(LeaveRequest updatedRequest) {
    _request = updatedRequest;
    notifyListeners();
  }

  // Helper Methods
  String _generateTextContent(LeaveRequest request) {
    return '''
LEAVE REQUEST DETAILS
=====================

BASIC INFORMATION:
------------------
Employee: ${request.employeeName}
Department: ${request.department}
Leave Type: ${request.leaveType}
Start Date: ${_formatDate(request.startDate)}
End Date: ${_formatDate(request.endDate)}
Duration: ${request.totalDays} days (${request.totalDays * 8} hours)
Applied Date: ${_formatDate(request.appliedDate)}
Status: ${request.status.toUpperCase()}

REASON FOR LEAVE:
-----------------
${request.reason}

APPROVAL STATUS:
----------------
Supervisor: ${request.supervisorApproval ?? 'Pending'}
${request.supervisorComments != null ? 'Comments: ${request.supervisorComments}' : ''}

HOD: ${request.hodApproval ?? 'Pending'}
${request.hodComments != null ? 'Comments: ${request.hodComments}' : ''}

ATTACHMENT:
-----------
${request.hasAttachment ? 'File: ${request.attachmentName}' : 'No attachment'}

REQUEST ID: ${request.id}
GENERATED ON: ${_formatDate(DateTime.now())}
============================================
''';
  }

  String _formatDate(DateTime date) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  void _showSuccess(String message) {
    print('✅ $message');
  }

  void _showError(String message) {
    print('❌ $message');
  }
}
import 'package:flutter/material.dart';
// ignore: unused_import
import 'package:http/http.dart' as http;
import '../models/leave_request.dart';
import '../models/employee.dart';
import '../services/leave_service.dart';
import '../services/supabase_storage_service.dart';

class ApprovalViewModel with ChangeNotifier {
  final LeaveRequest request;
  final Employee approver;
  
  String _decision = '';
  bool _isSubmitting = false;
  bool _isDownloading = false;

  ApprovalViewModel(this.request, this.approver);

  String get decision => _decision;
  bool get isSubmitting => _isSubmitting;
  bool get isDownloading => _isDownloading;

  void setDecision(String value) {
    _decision = value;
    notifyListeners();
  }

  void setIsSubmitting(bool value) {
    _isSubmitting = value;
    notifyListeners();
  }

  void setIsDownloading(bool value) {
    _isDownloading = value;
    notifyListeners();
  }

  Future<void> downloadAttachment(String filePath, BuildContext context) async {
    if (_isDownloading) return;
    
    setIsDownloading(true);
    
    try {
      print('📥 Starting download for supervisors/HODs: $filePath');
      
      // Use the universal download method from SupabaseStorageService
      await SupabaseStorageService.downloadAndOpenFile(
        filePath, 
        request.attachmentName ?? 'leave_document',
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Document download started successfully!'),
          backgroundColor: Colors.green,
        )
      );

    } catch (e) {
      print('❌ Download error for supervisors/HODs: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Download failed: $e'),
          backgroundColor: Colors.red,
        )
      );
    } finally {
      setIsDownloading(false);
    }
  }

  Future<void> submitDecision(String comments, BuildContext context) async {
    if (_isSubmitting) return;
    
    setIsSubmitting(true);

    try {
      if (_decision == 'rejected') {
        await LeaveService.rejectLeaveRequestWithBalanceRestore(
          request.id,
          '${approver.firstName} ${approver.lastName}',
          approver.role,
          comments,
        );
      } else {
        final role = approver.role.toLowerCase();
        LeaveRequest updatedRequest;
        
        if (role == 'supervisor' || role.contains('supervisor')) {
          updatedRequest = request.copyWith(
            supervisorApproval: _decision,
            supervisorComments: comments.isNotEmpty ? comments : null,
            status: _decision == 'approved' ? 'pending' : 'rejected',
          );
        } else if (role == 'hod' || role.contains('hod') || role.contains('head')) {
          updatedRequest = request.copyWith(
            hodApproval: _decision,
            hodComments: comments.isNotEmpty ? comments : null,
            status: _decision == 'approved' ? 'approved' : 'rejected',
          );
        } else {
          throw Exception('Invalid approver role');
        }

        await LeaveService.updateLeaveRequest(updatedRequest);
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Decision submitted successfully!'),
          backgroundColor: Colors.green,
        )
      );
      
      await Future.delayed(Duration(milliseconds: 1000));
      Navigator.pop(context, true);
      
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to submit decision: $e'),
          backgroundColor: Colors.red,
        )
      );
    } finally {
      setIsSubmitting(false);
    }
  }

  // Helper methods
  bool canApprove() {
    final role = approver.role.toLowerCase();
    
    if (_isSupervisor(role)) {
      return request.status.toLowerCase() == 'pending' &&
             (request.supervisorApproval == null || 
              request.supervisorApproval!.toLowerCase() == 'pending');
    } else if (_isHOD(role)) {
      return request.status.toLowerCase() == 'pending' &&
             request.supervisorApproval?.toLowerCase() == 'approved' &&
             (request.hodApproval == null || 
              request.hodApproval!.toLowerCase() == 'pending');
    }
    return false;
  }

  bool _isSupervisor(String role) {
    return role == 'supervisor' || role.contains('supervisor');
  }

  bool _isHOD(String role) {
    return role == 'hod' || role.contains('hod') || role.contains('head');
  }

  String getRoleDisplayName() {
    switch (approver.role.toLowerCase()) {
      case 'supervisor': return 'SUPERVISOR';
      case 'hod': return 'HOD';
      default: return approver.role.toUpperCase();
    }
  }

  String getApprovalMessage() {
    if (request.status.toLowerCase() == 'approved') return 'Approved';
    if (request.status.toLowerCase() == 'rejected') return 'Rejected';
    if (request.status.toLowerCase() == 'cancelled') return 'Cancelled';
    
    if (!canApprove()) {
      if (_isSupervisor(approver.role.toLowerCase()) && 
          request.supervisorApproval?.toLowerCase() == 'approved') {
        return 'You approved this request';
      }
      if (_isHOD(approver.role.toLowerCase()) && 
          request.supervisorApproval?.toLowerCase() != 'approved') {
        return 'Waiting for Supervisor';
      }
    }
    return 'Pending Approval';
  }

  Color getRoleColor() {
    switch (approver.role.toLowerCase()) {
      case 'supervisor': return Colors.green;
      case 'hod': return Colors.orange;
      default: return Colors.blue;
    }
  }

  Color getStatusColor(String status) {
    return status.toLowerCase() == 'approved'
        ? Colors.green
        : status.toLowerCase() == 'rejected'
            ? Colors.red
            : Colors.orange;
  }

  IconData getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'approved': return Icons.check_circle;
      case 'rejected': return Icons.cancel;
      case 'cancelled': return Icons.block;
      default: return Icons.pending;
    }
  }

  IconData getFileIcon(String? extension) {
    switch (extension?.toLowerCase()) {
      case 'pdf': return Icons.picture_as_pdf;
      case 'doc': case 'docx': return Icons.description;
      case 'jpg': case 'jpeg': case 'png': return Icons.image;
      default: return Icons.insert_drive_file;
    }
  }

  String getSanitizedReason(String reason) {
    if (reason.length > 100) {
      return '${reason.substring(0, 100)}...';
    }
    return reason;
  }

  bool hasAttachmentInfo() {
    return request.attachmentName != null && request.attachmentName!.isNotEmpty;
  }

  bool hasDownloadableAttachment() {
    return request.attachmentPath != null && 
           request.attachmentPath!.isNotEmpty;
  }

  bool hasFailedAttachment() {
    return request.attachmentName != null && 
           request.attachmentName!.isNotEmpty && 
           (request.attachmentPath == null || request.attachmentPath!.isEmpty);
  }
}
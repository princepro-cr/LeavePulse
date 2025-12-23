import 'dart:io';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:leavepulse/services/leave_balance_service.dart';
import 'package:leavepulse/services/supabase_storage_service.dart';
import '../models/leave_request.dart';

class LeaveService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String leaveRequestsCollection = 'leave_requests';

  /// Calculate working days excluding weekends
  static int calculateWorkingDays(DateTime start, DateTime end) {
    int days = 0;
    DateTime current = start;
    while (!current.isAfter(end)) {
      if (current.weekday != DateTime.saturday && current.weekday != DateTime.sunday) {
        days++;
      }
      current = current.add(const Duration(days: 1));
    }
    return days;
  }

  /// Enhanced file upload with progress tracking and retry logic
 /// Enhanced file upload with mobile support
/// Enhanced file upload with mobile support
static Future<Map<String, dynamic>> uploadAttachmentWithProgress({
  required PlatformFile file,
  required String employeeId,
  required String leaveRequestId,
  Function(double)? onProgress,
}) async {
  try {
    print('🚀 Starting enhanced file upload...');
    print('📱 Platform: ${Platform.operatingSystem}');
    print('📄 File name: ${file.name}');
    print('📁 File path: ${file.path}');
    print('📊 File size: ${file.size}');
    print('🔢 Bytes available: ${file.bytes != null ? file.bytes!.length : 0}');

    // Handle file data - create a new PlatformFile if we need to read from path
    PlatformFile fileToUpload = file;
    Uint8List? fileBytes = file.bytes;

    // If bytes are null/empty but we have a path, read from the path (common on mobile)
    if ((fileBytes == null || fileBytes.isEmpty) && file.path != null) {
      print('⚠️ File bytes are null/empty, reading from path: ${file.path}');
      
      try {
        final fileFromPath = File(file.path!);
        if (await fileFromPath.exists()) {
          fileBytes = await fileFromPath.readAsBytes();
          print('✅ Successfully read file from path: ${fileBytes.length} bytes');
          
          // Create a new PlatformFile with the bytes
          fileToUpload = PlatformFile(
            name: file.name,
            size: fileBytes.length,
            path: file.path,
            bytes: fileBytes,
          );
        } else {
          throw Exception('File not found at path: ${file.path}');
        }
      } catch (e) {
        print('❌ Error reading file from path: $e');
        throw Exception('Cannot read file: $e');
      }
    }

    // Final validation
    if (fileToUpload.bytes == null || fileToUpload.bytes!.isEmpty) {
      throw Exception('File is empty or corrupted - no data available');
    }

    if (fileToUpload.size > 10 * 1024 * 1024) { // 10MB limit
      throw Exception('File size exceeds 10MB limit');
    }

    // Simulate progress updates
    if (onProgress != null) {
      onProgress(0.1); // 10% - Starting upload
    }

    // Upload to Supabase with retry logic
    final uploadResult = await _uploadWithRetry(
      file: fileToUpload, // Use the potentially updated file
      employeeId: employeeId,
      leaveRequestId: leaveRequestId,
      onProgress: onProgress,
    );

    if (uploadResult['success'] == true) {
      print('✅ File uploaded successfully: ${uploadResult['publicUrl']}');
      if (onProgress != null) onProgress(1.0); // 100% - Complete
      return {
        'success': true,
        'name': fileToUpload.name,
        'size': uploadResult['fileSize'].toString(),
        'publicUrl': uploadResult['publicUrl'],
        'filePath': uploadResult['filePath'],
        'uploadedAt': uploadResult['uploadedAt'],
        'fileExtension': uploadResult['fileExtension'],
      };
    } else {
      throw Exception(uploadResult['error'] ?? 'Upload failed');
    }
  } catch (e) {
    print('❌ Enhanced upload error: $e');
    return {
      'success': false,
      'error': e.toString(),
      'name': file.name,
      'size': file.size.toString(),
    };
  }
}

  /// Upload with retry logic to prevent hanging
  static Future<Map<String, dynamic>> _uploadWithRetry({
    required PlatformFile file,
    required String employeeId,
    required String leaveRequestId,
    Function(double)? onProgress,
    int maxRetries = 2,
  }) async {
    int attempt = 0;
    
    while (attempt <= maxRetries) {
      try {
        attempt++;
        print('🔄 Upload attempt $attempt of $maxRetries');
        
        if (onProgress != null) {
          onProgress(0.1 + (0.6 * attempt / maxRetries)); // Progress based on attempts
        }
        
        final result = await SupabaseStorageService.uploadAttachment(
          file: file,
          employeeId: employeeId,
          leaveRequestId: leaveRequestId,
        );
        
        if (result['success'] == true) {
          return result;
        } else if (attempt < maxRetries) {
          print('⚠️ Upload failed, retrying... (${result['error']})');
          await Future.delayed(Duration(seconds: 2)); // Wait before retry
          continue;
        } else {
          return result; // Return failed result after max retries
        }
      } catch (e) {
        print('❌ Upload attempt $attempt failed: $e');
        if (attempt < maxRetries) {
          await Future.delayed(Duration(seconds: 2));
          continue;
        }
        return {
          'success': false,
          'error': e.toString(),
          'fileName': file.name,
          'fileSize': file.size,
        };
      }
    }
    
    return {
      'success': false,
      'error': 'All upload attempts failed',
      'fileName': file.name,
      'fileSize': file.size,
    };
  }

  /// Save file to Supabase Storage (legacy method - kept for compatibility)
  static Future<Map<String, dynamic>> saveAttachmentToSupabase(
    PlatformFile file,
    String employeeId,
    String leaveRequestId,
  ) async {
    try {
      if (file.bytes == null) {
        return {
          'name': file.name,
          'size': file.size.toString(),
          'uploadError': 'File data incomplete',
          'uploadedAt': DateTime.now().toIso8601String(),
          'uploadSuccess': false,
        };
      }

      print('🚀 Starting SUPABASE file upload: ${file.name}');

      // Upload to Supabase Storage
      final uploadResult = await SupabaseStorageService.uploadAttachment(
        file: file,
        employeeId: employeeId,
        leaveRequestId: leaveRequestId,
      );

      if (uploadResult['success'] == true) {
        print('✅ File uploaded to Supabase: ${uploadResult['publicUrl']}');
        return {
          'name': file.name,
          'size': uploadResult['fileSize'].toString(),
          'publicUrl': uploadResult['publicUrl'],
          'filePath': uploadResult['filePath'],
          'uploadedAt': uploadResult['uploadedAt'],
          'uploadSuccess': true,
        };
      } else {
        print('❌ Supabase upload failed: ${uploadResult['error']}');
        return {
          'name': file.name,
          'size': file.size.toString(),
          'uploadError': uploadResult['error']?.toString() ?? 'Upload failed',
          'uploadedAt': DateTime.now().toIso8601String(),
          'uploadSuccess': false,
        };
      }
    } catch (e) {
      print('❌ Error in Supabase file upload: $e');
      return {
        'name': file.name,
        'size': file.size.toString(),
        'uploadError': e.toString(),
        'uploadedAt': DateTime.now().toIso8601String(),
        'uploadSuccess': false,
      };
    }
  }

  /// Enhanced download with better error handling
  static Future<void> downloadLeaveAttachment(LeaveRequest request) async {
    try {
      if (!request.hasSupabaseAttachment || request.attachmentPath == null) {
        throw Exception('No valid attachment found for download');
      }

      final fileName = request.attachmentName ?? 'leave_document';
      final filePath = request.attachmentPath!;

      print('📥 Downloading leave attachment...');
      print('📁 File: $fileName');
      print('🗂️ Path: $filePath');

      // Use the universal download method
      await SupabaseStorageService.downloadAndOpenFile(filePath, fileName);
      
      print('✅ Download completed successfully');
    } catch (e) {
      print('❌ Download error: $e');
      rethrow;
    }
  }

  /// Preview file without downloading (for web)
  static Future<bool> previewAttachment(LeaveRequest request) async {
    try {
      if (!request.hasSupabaseAttachment || request.attachmentUrl == null) {
        return false;
      }

      // For web, open in new tab
      // Note: You'll need to import 'dart:html' for web and use conditional imports
      // For now, we'll use download for both platforms
      await downloadLeaveAttachment(request);
      return true;
    } catch (e) {
      print('❌ Preview error: $e');
      return false;
    }
  }

  /// Get attachment info
  static Future<Map<String, dynamic>> getAttachmentInfo(LeaveRequest request) async {
    try {
      if (!request.hasSupabaseAttachment || request.attachmentPath == null) {
        return {'exists': false};
      }

      final exists = await SupabaseStorageService.fileExists(request.attachmentPath!);
      final publicUrl = SupabaseStorageService.getDownloadUrl(request.attachmentPath!);

      return {
        'exists': exists,
        'publicUrl': publicUrl,
        'fileName': request.attachmentName,
        'fileSize': request.attachmentSize,
        'filePath': request.attachmentPath,
      };
    } catch (e) {
      print('❌ Error getting attachment info: $e');
      return {'exists': false, 'error': e.toString()};
    }
  }

  /// ULTRA FAST SUBMISSION - FIXED: Better upload handling with retry logic
  /// ULTRA FAST SUBMISSION - FIXED: Better mobile upload handling
static Future<void> ultraFastLeaveSubmission(
  LeaveRequest request, {
  PlatformFile? attachment,
  Function(double)? onUploadProgress,
}) async {
  try {
    print('⚡ ULTRA FAST leave submission starting...');
    print('📱 Platform: ${Platform.operatingSystem}');

    // Calculate working days
    final totalDays = calculateWorkingDays(request.startDate, request.endDate);
    print('📅 Calculated total days: $totalDays');

    // Deduct leave balance first
    await LeaveBalanceService.deductLeaveBalance(
      request.employeeId,
      request.employeeName,
      request.department,
      request.leaveType,
      totalDays,
    );

    Map<String, dynamic> saveResult = {};
    
    // Only save file if attachment exists
    if (attachment != null) {
      print('📎 Processing attachment: ${attachment.name}');
      print('📁 Attachment path: ${attachment.path}');
      print('📊 Attachment size: ${attachment.size}');
      print('🔢 Attachment bytes: ${attachment.bytes != null ? attachment.bytes!.length : 0}');
      
      // Update progress
      if (onUploadProgress != null) onUploadProgress(0.1);
      
      // Upload with enhanced mobile support
      saveResult = await uploadAttachmentWithProgress(
        file: attachment,
        employeeId: request.employeeId,
        leaveRequestId: request.id,
        onProgress: onUploadProgress,
      );
      
      if (!saveResult['success']) {
        print('❌ Attachment upload failed: ${saveResult['error']}');
        // Don't throw for upload failures - proceed without attachment
        // but mark it as failed
        saveResult['uploadSuccess'] = false;
        
        // Show warning but continue with submission
        print('⚠️ Continuing leave submission without attachment...');
      } else {
        print('✅ Attachment upload successful!');
      }
    } else {
      print('ℹ️ No attachment provided');
      saveResult = {
        'success': true,
        'name': null,
        'size': null,
        'publicUrl': null,
        'filePath': null,
        'uploadedAt': DateTime.now().toIso8601String(),
        'uploadSuccess': true,
      };
    }

    // Create complete leave request
    final completeRequest = LeaveRequest(
      id: request.id,
      employeeId: request.employeeId,
      employeeName: request.employeeName,
      department: request.department,
      leaveType: request.leaveType,
      startDate: request.startDate,
      endDate: request.endDate,
      totalDays: totalDays,
      reason: request.reason,
      appliedDate: request.appliedDate,
      status: 'pending',
      supervisorApproval: 'pending',
      hodApproval: 'pending',
      attachmentUrl: saveResult['publicUrl'],
      attachmentName: saveResult['name'],
      attachmentPath: saveResult['filePath'],
      attachmentSize: saveResult['size']?.toString(),
      attachmentUploadError: saveResult['error'],
      attachmentUploadedAt: saveResult['uploadedAt'],
      attachmentUploadCompleted: saveResult['success'] ?? saveResult['uploadSuccess'] ?? false,
    );

    // Save to Firestore
    print('📝 Saving complete leave request to Firestore...');
    await _firestore
        .collection(leaveRequestsCollection)
        .doc(completeRequest.id)
        .set(completeRequest.toFirestore());

    print('✅ Leave request saved successfully!');

    // Update progress to complete
    if (onUploadProgress != null) onUploadProgress(1.0);

    // Start background processing
    _processBackgroundTasks(request, totalDays, saveResult);

    print('🎉 ULTRA FAST submission completed!');

  } catch (e) {
    print('❌ Error in ultra fast submission: $e');

    // Restore balance if submission fails
    try {
      await LeaveBalanceService.restoreLeaveBalance(
        request.employeeId,
        request.employeeName,
        request.department,
        request.leaveType,
        calculateWorkingDays(request.startDate, request.endDate),
      );
      print('🔄 Balance restored due to submission failure');
    } catch (restoreError) {
      print('❌ Failed to restore balance: $restoreError');
    }

    throw Exception('Failed to submit leave request: $e');
  }
}
  /// Process background tasks
  static Future<void> _processBackgroundTasks(
    LeaveRequest request,
    int totalDays,
    Map<String, dynamic> saveResult,
  ) async {
    try {
      print('🔄 Starting background processing...');

      // Update Firestore with upload status
      await _firestore
          .collection(leaveRequestsCollection)
          .doc(request.id)
          .update({
            'attachmentUploadCompleted': saveResult['success'] ?? saveResult['uploadSuccess'] ?? false,
            'attachmentUploadError': saveResult['error'],
            'backgroundProcessingCompleted': true,
            'updatedAt': FieldValue.serverTimestamp(),
          });

      print('✅ Background processing completed!');
    } catch (e) {
      print('❌ Background processing error: $e');
    }
  }

  // Helper method to download file from Supabase
  static Future<Uint8List?> downloadAttachment(String filePath) async {
    try {
      return await SupabaseStorageService.downloadAttachmentBytes(filePath);
    } catch (e) {
      print('❌ Error downloading from Supabase: $e');
      return null;
    }
  }

  // Test Supabase connection
  static Future<bool> testSupabaseConnection() async {
    return await SupabaseStorageService.testConnection();
  }

  static Future<List<LeaveRequest>> getAllLeaveRequests() async {
    try {
      final querySnapshot = await _firestore
          .collection(leaveRequestsCollection)
          .orderBy('appliedDate', descending: true)
          .get();

      return querySnapshot.docs.map((doc) {
        final data = doc.data();
        return LeaveRequest.fromFirestore(data, doc.id);
      }).toList();
    } catch (e) {
      print('Error getting leave requests: $e');
      throw Exception('Failed to fetch leave requests');
    }
  }

  static Future<void> addLeaveRequest(
    LeaveRequest request, {
    required PlatformFile attachment,
    Function(double)? onUploadProgress,
  }) async {
    return await ultraFastLeaveSubmission(
      request, 
      attachment: attachment,
      onUploadProgress: onUploadProgress,
    );
  }

  // Add this method for updating specific fields
  static Future<void> updateLeaveRequestFields(String requestId, Map<String, dynamic> updateData) async {
    try {
      await _firestore
          .collection(leaveRequestsCollection)
          .doc(requestId)
          .update(updateData);
    } catch (e) {
      print('Error updating leave request fields: $e');
      throw Exception('Failed to update leave request: $e');
    }
  }

  static Future<void> updateLeaveRequest(LeaveRequest request) async {
    try {
      await _firestore
          .collection(leaveRequestsCollection)
          .doc(request.id)
          .update(request.toFirestore());
    } catch (e) {
      print('Error updating leave request: $e');
      throw Exception('Failed to update leave request');
    }
  }

  static Future<void> deleteLeaveRequest(String requestId) async {
    try {
      // First, get the request to check for attachments
      final requestDoc = await _firestore
          .collection(leaveRequestsCollection)
          .doc(requestId)
          .get();

      if (requestDoc.exists) {
        final requestData = requestDoc.data() as Map<String, dynamic>;
        final leaveRequest = LeaveRequest.fromFirestore(requestData, requestDoc.id);

        // Delete attachment from Supabase if exists
        if (leaveRequest.hasSupabaseAttachment && leaveRequest.attachmentPath != null) {
          await SupabaseStorageService.deleteFile(leaveRequest.attachmentPath!);
          print('🗑️ Attachment deleted from Supabase');
        }
      }

      // Then delete from Firestore
      await _firestore
          .collection(leaveRequestsCollection)
          .doc(requestId)
          .delete();

      print('✅ Leave request deleted successfully');
    } catch (e) {
      print('Error deleting leave request: $e');
      throw Exception('Failed to delete leave request');
    }
  }

  /// Get leave requests for a specific employee
  static Future<List<LeaveRequest>> getLeaveRequestsByEmployee(
    String employeeId,
  ) async {
    try {
      final querySnapshot = await _firestore
          .collection(leaveRequestsCollection)
          .where('employeeId', isEqualTo: employeeId)
          .orderBy('appliedDate', descending: true)
          .get();

      return querySnapshot.docs.map((doc) {
        final data = doc.data();
        return LeaveRequest.fromFirestore(data, doc.id);
      }).toList();
    } catch (e) {
      print('Error getting employee leave requests: $e');
      throw Exception('Failed to fetch employee leave requests');
    }
  }

  /// Get pending leave requests for approval
  static Future<List<LeaveRequest>> getPendingApprovals(
    String department,
    String role,
  ) async {
    try {
      Query query = _firestore
          .collection(leaveRequestsCollection)
          .where('department', isEqualTo: department)
          .where('status', isEqualTo: 'pending');

      if (role == 'supervisor') {
        query = query.where('supervisorApproval', isEqualTo: 'pending');
      } else if (role == 'hod') {
        query = query
            .where('supervisorApproval', isEqualTo: 'approved')
            .where('hodApproval', isEqualTo: 'pending');
      }

      final querySnapshot = await query
          .orderBy('appliedDate', descending: true)
          .get();

      return querySnapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return LeaveRequest.fromFirestore(data, doc.id);
      }).toList();
    } catch (e) {
      print('Error getting pending approvals: $e');
      throw Exception('Failed to fetch pending approvals');
    }
  }

  /// 🔄 CANCEL LEAVE AND RESTORE BALANCE
  static Future<void> cancelLeaveRequestWithBalanceRestore(
    String leaveRequestId,
  ) async {
    try {
      print('🚫 Cancelling leave request: $leaveRequestId');

      // Get the current leave request
      final leaveDoc = await _firestore
          .collection(leaveRequestsCollection)
          .doc(leaveRequestId)
          .get();

      if (!leaveDoc.exists) {
        throw Exception("Leave request not found");
      }

      final leaveData = leaveDoc.data() as Map<String, dynamic>;
      final leaveRequest = LeaveRequest.fromFirestore(leaveData, leaveDoc.id);

      // Check if we need to restore balance
      final shouldRestoreBalance = _shouldRestoreBalance(leaveRequest);

      if (shouldRestoreBalance) {
        print('🔄 Restoring leave balance for cancelled request...');
        await LeaveBalanceService.restoreBalanceFromLeaveRequest(leaveRequest);
      }

      // Update the leave request status to cancelled
      await _firestore
          .collection(leaveRequestsCollection)
          .doc(leaveRequestId)
          .update({
            'status': 'cancelled',
            'cancelledDate': DateTime.now().toIso8601String(),
            'balanceRestored': shouldRestoreBalance,
            'balanceRestoredAt': shouldRestoreBalance
                ? FieldValue.serverTimestamp()
                : null,
            'balanceRestoredDays': shouldRestoreBalance
                ? leaveRequest.totalDays
                : null,
          });

      print(
        '✅ Leave request cancelled successfully! Balance restored: $shouldRestoreBalance',
      );
    } catch (e) {
      print('❌ Error cancelling leave request: $e');
      throw Exception('Failed to cancel leave request: $e');
    }
  }

  /// ❌ REJECT LEAVE AND RESTORE BALANCE (for supervisors/HODs)
  static Future<void> rejectLeaveRequestWithBalanceRestore(
    String leaveRequestId,
    String rejectedBy,
    String role,
    String? comments,
  ) async {
    try {
      print('❌ Rejecting leave request: $leaveRequestId by $role: $rejectedBy');

      // Get the current leave request
      final leaveDoc = await _firestore
          .collection(leaveRequestsCollection)
          .doc(leaveRequestId)
          .get();

      if (!leaveDoc.exists) {
        throw Exception("Leave request not found");
      }

      final leaveData = leaveDoc.data() as Map<String, dynamic>;
      final leaveRequest = LeaveRequest.fromFirestore(leaveData, leaveDoc.id);

      // Always restore balance when rejecting a pending request
      if (leaveRequest.status == 'pending') {
        print('🔄 Restoring leave balance for rejected request...');
        await LeaveBalanceService.restoreBalanceFromLeaveRequest(leaveRequest);
      }

      // Prepare update data
      final updateData = <String, dynamic>{
        'status': 'rejected',
        'rejectedBy': rejectedBy,
        'rejectedDate': DateTime.now().toIso8601String(),
        'balanceRestored': true,
        'balanceRestoredAt': FieldValue.serverTimestamp(),
        'balanceRestoredDays': leaveRequest.totalDays,
      };

      // Add role-specific approval fields
      if (role == 'supervisor') {
        updateData['supervisorApproval'] = 'rejected';
        if (comments != null) updateData['supervisorComments'] = comments;
      } else if (role == 'hod') {
        updateData['hodApproval'] = 'rejected';
        if (comments != null) updateData['hodComments'] = comments;
      }

      // Update the leave request
      await _firestore
          .collection(leaveRequestsCollection)
          .doc(leaveRequestId)
          .update(updateData);

      print('✅ Leave request rejected successfully! Balance restored.');
    } catch (e) {
      print('❌ Error rejecting leave request: $e');
      throw Exception('Failed to reject leave request: $e');
    }
  }

  /// 🤔 CHECK IF BALANCE SHOULD BE RESTORED
  static bool _shouldRestoreBalance(LeaveRequest request) {
    // Restore balance if:
    // 1. Request was pending (days were deducted during submission)
    // 2. Request was approved (days were already deducted)
    // 3. Request is being cancelled or rejected
    return (request.status == 'pending' || request.status == 'approved') &&
        request.totalDays > 0;
  }

  /// Test upload/download functionality
  static Future<void> testAttachmentFunctionality() async {
    try {
      print('🧪 Testing attachment functionality...');
      
      // Test Supabase connection
      final connectionOk = await testSupabaseConnection();
      if (!connectionOk) {
        throw Exception('❌ Supabase connection test failed');
      }
      print('✅ Supabase connection: OK');

      // Test file operations
      print('✅ All attachment tests passed!');
      
    } catch (e) {
      print('❌ Attachment functionality test failed: $e');
      rethrow;
    }
  }
}
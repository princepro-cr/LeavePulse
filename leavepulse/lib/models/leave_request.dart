// models/leave_request.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class LeaveRequest {
  final String id;
  final String employeeId;
  final String employeeName;
  final String department;
  final String leaveType;
  final DateTime startDate;
  final DateTime endDate;
  final int totalDays;
  final String reason;
  final DateTime appliedDate;
  final String status;
  final String? supervisorApproval;
  final String? hodApproval;
  final String? supervisorComments;
  final String? hodComments;
  
  // Attachment fields
  final String? attachmentUrl;
  final String? attachmentName;
  final String? attachmentPath;
  final String? attachmentSize;
  final String? attachmentUploadError;
  final String? attachmentUploadedAt;

  // New fields for fast submission
  final bool? attachmentUploadCompleted;
  final bool? backgroundProcessingCompleted;
  final String? backgroundProcessingError;
  final String? rejectionReason;

  LeaveRequest({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    required this.department,
    required this.leaveType,
    required this.startDate,
    required this.endDate,
    required this.totalDays,
    required this.reason,
    required this.appliedDate,
    required this.status,
    this.supervisorApproval,
    this.hodApproval,
    this.supervisorComments,
    this.hodComments,
    this.attachmentUrl,
    this.attachmentName,
    this.attachmentPath,
    this.attachmentSize,
    this.attachmentUploadError,
    this.attachmentUploadedAt,
    this.attachmentUploadCompleted,
    this.backgroundProcessingCompleted,
    this.backgroundProcessingError,
    this.rejectionReason,
  });

  bool get hasAttachment {
    return attachmentName != null;
  }

  bool get hasSuccessfulAttachment {
    return attachmentUrl != null && attachmentName != null;
  }

  bool get hasFailedAttachment {
    return attachmentUrl == null && attachmentName != null;
  }

  bool get canCancel {
    return status.toLowerCase() == 'pending' &&
        (supervisorApproval == null || supervisorApproval == 'pending') &&
        (hodApproval == null || hodApproval == 'pending');
  }

  // New: Check if leave is in processing state (for fast submission)
  bool get isProcessing {
    return status.toLowerCase() == 'processing';
  }

  // New: Check if leave submission failed
  bool get hasFailed {
    return status.toLowerCase() == 'failed';
  }

  // Check if this request has a Supabase attachment
  bool get hasSupabaseAttachment {
    return attachmentPath != null && 
           attachmentPath!.isNotEmpty && 
           attachmentUrl != null;
  }

  // Fixed updateApproval method - removed status parameter
  LeaveRequest updateApproval({
    String? supervisorApproval,
    String? hodApproval,
    String? supervisorComments,
    String? hodComments,
  }) {
    // Determine the overall status based on approvals
    String newStatus = this.status;
    
    if (supervisorApproval == 'rejected' || hodApproval == 'rejected') {
      newStatus = 'rejected';
    } else if (supervisorApproval == 'approved' && hodApproval == 'approved') {
      newStatus = 'approved';
    } else if (supervisorApproval == 'approved' && (hodApproval == null || hodApproval == 'pending')) {
      newStatus = 'pending';
    } else if (hodApproval == 'approved' && (supervisorApproval == null || supervisorApproval == 'pending')) {
      newStatus = 'pending';
    }

    return LeaveRequest(
      id: id,
      employeeId: employeeId,
      employeeName: employeeName,
      department: department,
      leaveType: leaveType,
      startDate: startDate,
      endDate: endDate,
      totalDays: totalDays,
      reason: reason,
      appliedDate: appliedDate,
      status: newStatus, // Use the calculated status, not a parameter
      supervisorApproval: supervisorApproval ?? this.supervisorApproval,
      hodApproval: hodApproval ?? this.hodApproval,
      supervisorComments: supervisorComments ?? this.supervisorComments,
      hodComments: hodComments ?? this.hodComments,
      attachmentUrl: attachmentUrl,
      attachmentName: attachmentName,
      attachmentPath: attachmentPath,
      attachmentSize: attachmentSize,
      attachmentUploadError: attachmentUploadError,
      attachmentUploadedAt: attachmentUploadedAt,
      attachmentUploadCompleted: attachmentUploadCompleted,
      backgroundProcessingCompleted: backgroundProcessingCompleted,
      backgroundProcessingError: backgroundProcessingError,
      rejectionReason: rejectionReason,
    );
  }

  // Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'employeeId': employeeId,
      'employeeName': employeeName,
      'department': department,
      'leaveType': leaveType,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'totalDays': totalDays,
      'reason': reason,
      'appliedDate': Timestamp.fromDate(appliedDate),
      'status': status,
      'supervisorApproval': supervisorApproval,
      'hodApproval': hodApproval,
      'supervisorComments': supervisorComments,
      'hodComments': hodComments,
      'attachmentUrl': attachmentUrl,
      'attachmentName': attachmentName,
      'attachmentPath': attachmentPath,
      'attachmentSize': attachmentSize,
      'attachmentUploadError': attachmentUploadError,
      'attachmentUploadedAt': attachmentUploadedAt,
      // New fields
      'attachmentUploadCompleted': attachmentUploadCompleted,
      'backgroundProcessingCompleted': backgroundProcessingCompleted,
      'backgroundProcessingError': backgroundProcessingError,
      'rejectionReason': rejectionReason,
      // Add server timestamp for created/updated tracking
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  // Create from Firestore document
  factory LeaveRequest.fromFirestore(Map<String, dynamic> data, String id) {
    return LeaveRequest(
      id: id,
      employeeId: data['employeeId'] ?? '',
      employeeName: data['employeeName'] ?? '',
      department: data['department'] ?? '',
      leaveType: data['leaveType'] ?? '',
      startDate: (data['startDate'] as Timestamp).toDate(),
      endDate: (data['endDate'] as Timestamp).toDate(),
      totalDays: data['totalDays'] ?? 0,
      reason: data['reason'] ?? '',
      appliedDate: (data['appliedDate'] as Timestamp).toDate(),
      status: data['status'] ?? 'pending',
      supervisorApproval: data['supervisorApproval'],
      hodApproval: data['hodApproval'],
      supervisorComments: data['supervisorComments'],
      hodComments: data['hodComments'],
      attachmentUrl: data['attachmentUrl'],
      attachmentName: data['attachmentName'],
      attachmentPath: data['attachmentPath'],
      attachmentSize: data['attachmentSize'],
      attachmentUploadError: data['attachmentUploadError'],
      attachmentUploadedAt: data['attachmentUploadedAt'],
      // New fields
      attachmentUploadCompleted: data['attachmentUploadCompleted'],
      backgroundProcessingCompleted: data['backgroundProcessingCompleted'],
      backgroundProcessingError: data['backgroundProcessingError'],
      rejectionReason: data['rejectionReason'],
    );
  }

  // Cancel method
  LeaveRequest cancel() {
    return LeaveRequest(
      id: id,
      employeeId: employeeId,
      employeeName: employeeName,
      department: department,
      leaveType: leaveType,
      startDate: startDate,
      endDate: endDate,
      totalDays: totalDays,
      reason: reason,
      appliedDate: appliedDate,
      status: 'cancelled',
      supervisorApproval: supervisorApproval,
      hodApproval: hodApproval,
      supervisorComments: supervisorComments,
      hodComments: hodComments,
      attachmentUrl: attachmentUrl,
      attachmentName: attachmentName,
      attachmentPath: attachmentPath,
      attachmentSize: attachmentSize,
      attachmentUploadError: attachmentUploadError,
      attachmentUploadedAt: attachmentUploadedAt,
      attachmentUploadCompleted: attachmentUploadCompleted,
      backgroundProcessingCompleted: backgroundProcessingCompleted,
      backgroundProcessingError: backgroundProcessingError,
      rejectionReason: rejectionReason,
    );
  }

  // Create a copy with updated fields (for background processing)
  LeaveRequest copyWith({
    String? status,
    String? supervisorApproval,
    String? hodApproval,
    String? supervisorComments,
    String? hodComments,
    String? attachmentUrl,
    String? attachmentName,
    String? attachmentPath,
    String? attachmentSize,
    String? attachmentUploadError,
    String? attachmentUploadedAt,
    bool? attachmentUploadCompleted,
    bool? backgroundProcessingCompleted,
    String? backgroundProcessingError,
    String? rejectionReason,
    int? totalDays,
  }) {
    return LeaveRequest(
      id: id,
      employeeId: employeeId,
      employeeName: employeeName,
      department: department,
      leaveType: leaveType,
      startDate: startDate,
      endDate: endDate,
      totalDays: totalDays ?? this.totalDays,
      reason: reason,
      appliedDate: appliedDate,
      status: status ?? this.status,
      supervisorApproval: supervisorApproval ?? this.supervisorApproval,
      hodApproval: hodApproval ?? this.hodApproval,
      supervisorComments: supervisorComments ?? this.supervisorComments,
      hodComments: hodComments ?? this.hodComments,
      attachmentUrl: attachmentUrl ?? this.attachmentUrl,
      attachmentName: attachmentName ?? this.attachmentName,
      attachmentPath: attachmentPath ?? this.attachmentPath,
      attachmentSize: attachmentSize ?? this.attachmentSize,
      attachmentUploadError: attachmentUploadError ?? this.attachmentUploadError,
      attachmentUploadedAt: attachmentUploadedAt ?? this.attachmentUploadedAt,
      attachmentUploadCompleted: attachmentUploadCompleted ?? this.attachmentUploadCompleted,
      backgroundProcessingCompleted: backgroundProcessingCompleted ?? this.backgroundProcessingCompleted,
      backgroundProcessingError: backgroundProcessingError ?? this.backgroundProcessingError,
      rejectionReason: rejectionReason ?? this.rejectionReason,
    );
  }

  // Create processing instance for fast submission
  LeaveRequest asProcessing() {
    return copyWith(status: 'processing');
  }

  // Create failed instance for background processing errors
  LeaveRequest asFailed(String error) {
    return copyWith(
      status: 'failed',
      backgroundProcessingError: error,
    );
  }

  // Create completed instance after background processing
  LeaveRequest asCompleted({
    required String attachmentUrl,
    required String attachmentPath,
    required int finalTotalDays,
  }) {
    return copyWith(
      status: 'pending',
      attachmentUrl: attachmentUrl,
      attachmentPath: attachmentPath,
      totalDays: finalTotalDays,
      attachmentUploadCompleted: true,
      backgroundProcessingCompleted: true,
      attachmentUploadedAt: DateTime.now().toIso8601String(),
    );
  }

  // Create a new leave request with Supabase attachment info
  LeaveRequest withSupabaseAttachment({
    required String filePath,
    required String publicUrl,
    required int fileSize,
  }) {
    return copyWith(
      attachmentPath: filePath,
      attachmentUrl: publicUrl,
      attachmentSize: fileSize.toString(),
      attachmentUploadCompleted: true,
      attachmentUploadedAt: DateTime.now().toIso8601String(),
    );
  }

  // Check if this is a valid leave request for display
  bool get isValidForDisplay {
    // Exclude processing and failed states from normal displays
    return !isProcessing && !hasFailed;
  }

  // Get status color for UI
  Map<String, Color> get statusColor {
    switch (status.toLowerCase()) {
      case 'pending':
        return {'background': Colors.orange.shade100, 'text': Colors.orange.shade800};
      case 'approved':
        return {'background': Colors.green.shade100, 'text': Colors.green.shade800};
      case 'rejected':
        return {'background': Colors.red.shade100, 'text': Colors.red.shade800};
      case 'cancelled':
        return {'background': Colors.grey.shade300, 'text': Colors.grey.shade700};
      case 'processing':
        return {'background': Colors.blue.shade100, 'text': Colors.blue.shade800};
      case 'failed':
        return {'background': Colors.red.shade100, 'text': Colors.red.shade800};
      default:
        return {'background': Colors.grey.shade200, 'text': Colors.grey.shade600};
    }
  }
}
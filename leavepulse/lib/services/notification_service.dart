import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:leavepulse/models/notification_model.dart';
import 'package:leavepulse/models/employee.dart';
import 'package:leavepulse/models/leave_request.dart';

class NotificationService {
  static const String _resendApiKey = 're_BAWosfBW_JHSkA7VyQqfMCwNcKqj2KzqD';
  static const String _fromEmail = 'onboarding@resend.dev';
  
  static StreamSubscription<QuerySnapshot>? _leaveRequestsSubscription;

  // Send notification email
  static Future<void> sendNotificationEmail({
    required String toEmail,
    required String employeeName,
    required String subject,
    required String message,
    required String notificationType,
  }) async {
    try {
      print('📧 Sending notification email to: $toEmail');
      print('📧 Subject: $subject');
      
      final emailData = {
        'from': 'LeavePulse <$_fromEmail>',
        'to': [toEmail],
        'subject': subject,
        'html': _buildNotificationEmail(
          employeeName: employeeName,
          subject: subject,
          message: message,
          notificationType: notificationType,
        ),
      };

      print('📧 Email data prepared, sending to Resend...');

      final response = await http.post(
        Uri.parse('https://api.resend.com/emails'),
        headers: {
          'Authorization': 'Bearer $_resendApiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(emailData),
      ).timeout(const Duration(seconds: 15));

      print('📧 Resend Response - Status: ${response.statusCode}');
      print('📧 Resend Response - Body: ${response.body}');

      if (response.statusCode == 200) {
        print('✅ Notification email sent successfully to: $toEmail');
        
        // Parse response to get email ID
        final responseData = jsonDecode(response.body);
        final emailId = responseData['id'];
        print('📧 Email ID: $emailId');
      } else {
        print('❌ Failed to send notification email: ${response.statusCode}');
        print('❌ Error details: ${response.body}');
      }
    } catch (e) {
      print('❌ Notification email error: $e');
    }
  }

  static String _buildNotificationEmail({
    required String employeeName,
    required String subject,
    required String message,
    required String notificationType,
  }) {
    String headerColor = '#667eea';
    String icon = '📋';
    
    if (notificationType == 'leave_approval') {
      headerColor = '#48bb78';
      icon = '✅';
    } else if (notificationType == 'leave_rejection') {
      headerColor = '#e53e3e';
      icon = '❌';
    } else if (notificationType == 'leave_submission') {
      headerColor = '#ed8936';
      icon = '📝';
    } else if (notificationType == 'supervisor_approval') {
      headerColor = '#10B981';
      icon = '👍';
    } else if (notificationType == 'supervisor_rejection') {
      headerColor = '#EF4444';
      icon = '👎';
    } else if (notificationType == 'hod_approval') {
      headerColor = '#059669';
      icon = '👔';
    } else if (notificationType == 'hod_rejection') {
      headerColor = '#DC2626';
      icon = '❌';
    }

    return '''
<!DOCTYPE html>
<html>
<head>
    <meta charset="utf-8">
    <style>
        body { font-family: Arial, sans-serif; line-height: 1.6; color: #333; margin: 0; padding: 0; }
        .container { max-width: 600px; margin: 0 auto; background: white; }
        .header { background: $headerColor; color: white; padding: 20px; text-align: center; }
        .content { padding: 20px; }
        .footer { text-align: center; margin-top: 20px; color: #718096; font-size: 12px; padding: 20px; }
    </style>
</head>
<body>
    <div class="container">
        <div class="header">
            <h1>$icon $subject</h1>
        </div>
        <div class="content">
            <p>Dear <strong>$employeeName</strong>,</p>
            <p>$message</p>
            <p>Best regards,<br><strong>LeavePulse Team</strong></p>
        </div>
        <div class="footer">
            <p>This is an automated notification. Please do not reply to this email.</p>
        </div>
    </div>
</body>
</html>
''';
  }

  // Watch for leave request changes and create notifications
  static void watchLeaveRequestsForNotifications() {
    try {
      print('👀 Starting to watch leave requests for notifications...');
      
      // Cancel existing subscription if any
      _leaveRequestsSubscription?.cancel();
      
      _leaveRequestsSubscription = FirebaseFirestore.instance
          .collection('leave_requests')
          .snapshots()
          .listen((snapshot) {
        print('📝 Detected ${snapshot.docChanges.length} changes in leave_requests');
        
        for (final docChange in snapshot.docChanges) {
          final leaveData = docChange.doc.data();
          if (leaveData != null) {
            try {
              final leaveRequest = LeaveRequest.fromFirestore(leaveData, docChange.doc.id);
              _handleLeaveRequestChange(leaveRequest, docChange.type);
            } catch (e) {
              print('❌ Error parsing leave request: $e');
            }
          }
        }
      }, onError: (error) {
        print('❌ Error watching leave requests: $error');
      });

      print('✅ Successfully started watching leave requests');
    } catch (e) {
      print('❌ Error setting up leave request watcher: $e');
    }
  }

  static void _handleLeaveRequestChange(LeaveRequest leaveRequest, DocumentChangeType changeType) {
    print('🔄 Handling leave request change: ${leaveRequest.id}, type: $changeType');
    
    switch (changeType) {
      case DocumentChangeType.added:
        _handleNewLeaveRequest(leaveRequest);
        break;
      case DocumentChangeType.modified:
        _handleLeaveRequestUpdate(leaveRequest);
        break;
      default:
        break;
    }
  }

  static void _handleNewLeaveRequest(LeaveRequest leaveRequest) {
    print('🆕 New leave request detected: ${leaveRequest.id} for ${leaveRequest.employeeName}');
    
    // Get supervisors/HODs to notify
    _getSupervisorsForDepartment(leaveRequest.department).then((supervisors) {
      print('👥 Found ${supervisors.length} supervisors for department: ${leaveRequest.department}');
      for (final supervisor in supervisors) {
        _createLeaveSubmissionNotification(leaveRequest, supervisor);
      }
    }).catchError((error) {
      print('❌ Error getting supervisors: $error');
    });
  }

  static void _handleLeaveRequestUpdate(LeaveRequest leaveRequest) {
    print('📝 Leave request updated: ${leaveRequest.id}');
    print('🔄 Status: ${leaveRequest.status}');
    print('👨‍💼 Supervisor Approval: ${leaveRequest.supervisorApproval}');
    print('👔 HOD Approval: ${leaveRequest.hodApproval}');
    
    // Check for supervisor decision
    if (_hasSupervisorDecision(leaveRequest)) {
      _createSupervisorDecisionNotification(leaveRequest);
    }
    
    // Check for HOD decision
    if (_hasHodDecision(leaveRequest)) {
      _createHodDecisionNotification(leaveRequest);
    }
    
    // Check for final decision
    if (_hasFinalDecision(leaveRequest)) {
      _createFinalDecisionNotification(leaveRequest);
    }
  }

  static bool _hasSupervisorDecision(LeaveRequest leaveRequest) {
    return leaveRequest.supervisorApproval == 'approved' || 
           leaveRequest.supervisorApproval == 'rejected';
  }

  static bool _hasHodDecision(LeaveRequest leaveRequest) {
    return leaveRequest.hodApproval == 'approved' || 
           leaveRequest.hodApproval == 'rejected';
  }

  static bool _hasFinalDecision(LeaveRequest leaveRequest) {
    return leaveRequest.status.toLowerCase() == 'approved' || 
           leaveRequest.status.toLowerCase() == 'rejected';
  }

  static Future<void> _createLeaveSubmissionNotification(
    LeaveRequest leaveRequest, 
    Employee supervisor
  ) async {
    try {
      final title = '📋 New Leave Request from ${leaveRequest.employeeName}';
      final message = '${leaveRequest.employeeName} has submitted a ${leaveRequest.leaveType} leave request for ${leaveRequest.totalDays} days. Please review it.';

      final notification = NotificationModel(
        id: '${DateTime.now().millisecondsSinceEpoch}_${leaveRequest.id}_${supervisor.id}',
        title: title,
        message: message,
        type: 'leave_submission',
        timestamp: DateTime.now(),
        recipientId: supervisor.id,
        leaveRequestId: leaveRequest.id,
        isRead: false,
        data: {
          'employeeName': leaveRequest.employeeName,
          'employeeId': leaveRequest.employeeId,
          'leaveType': leaveRequest.leaveType,
          'totalDays': leaveRequest.totalDays,
          'startDate': leaveRequest.startDate.toIso8601String(),
          'endDate': leaveRequest.endDate.toIso8601String(),
          'reason': leaveRequest.reason,
          'requiresAction': true,
        },
      );

      await FirebaseFirestore.instance
          .collection('notifications')
          .doc(notification.id)
          .set(notification.toFirestore());
      
      print('💾 Notification saved to Firestore: ${notification.id}');

      // Send email notification
      await sendNotificationEmail(
        toEmail: supervisor.email,
        employeeName: '${supervisor.firstName} ${supervisor.lastName}',
        subject: title,
        message: message,
        notificationType: 'leave_submission',
      );

      print('📢 Created submission notification for supervisor: ${supervisor.email}');
    } catch (e) {
      print('❌ Error creating submission notification: $e');
    }
  }

  static Future<void> _createSupervisorDecisionNotification(LeaveRequest leaveRequest) async {
    try {
      // Get employee details
      final employee = await _getEmployeeById(leaveRequest.employeeId);
      if (employee == null) {
        print('❌ Employee not found for ID: ${leaveRequest.employeeId}');
        return;
      }

      final isApproved = leaveRequest.supervisorApproval == 'approved';
      final notificationType = isApproved ? 'supervisor_approval' : 'supervisor_rejection';
      final icon = isApproved ? '👍' : '👎';
      final statusText = isApproved ? 'Reviewed & Recommended' : 'Not Recommended';
      final comments = leaveRequest.supervisorComments ?? '';
      
      final title = '$icon Supervisor $statusText';
      final message = isApproved 
          ? 'Your ${leaveRequest.leaveType} leave request for ${leaveRequest.totalDays} days has been reviewed and recommended for approval by your Supervisor. It will now be reviewed by the Head of Department.${comments.isNotEmpty ? '\n\nSupervisor Comments: $comments' : ''}'
          : 'Your ${leaveRequest.leaveType} leave request for ${leaveRequest.totalDays} days has been reviewed and not recommended by your Supervisor.${comments.isNotEmpty ? '\n\nSupervisor Comments: $comments' : ''}';

      final notification = NotificationModel(
        id: '${DateTime.now().millisecondsSinceEpoch}_${leaveRequest.id}_supervisor',
        title: title,
        message: message,
        type: notificationType,
        timestamp: DateTime.now(),
        recipientId: leaveRequest.employeeId,
        leaveRequestId: leaveRequest.id,
        isRead: false,
        data: {
          'leaveType': leaveRequest.leaveType,
          'totalDays': leaveRequest.totalDays,
          'decidedBy': 'Supervisor',
          'isApproved': isApproved,
          'supervisorComments': comments,
          'status': leaveRequest.status,
          'approvalLevel': 'supervisor',
        },
      );

      await FirebaseFirestore.instance
          .collection('notifications')
          .doc(notification.id)
          .set(notification.toFirestore());
      
      print('💾 Supervisor decision notification saved to Firestore: ${notification.id}');

      // Send email notification to employee
      await sendNotificationEmail(
        toEmail: employee.email,
        employeeName: '${employee.firstName} ${employee.lastName}',
        subject: title,
        message: message,
        notificationType: notificationType,
      );

      print('📢 Created supervisor decision notification for employee: ${employee.email}');
      print('💬 Supervisor decision: $statusText');
    } catch (e) {
      print('❌ Error creating supervisor decision notification: $e');
    }
  }

  static Future<void> _createHodDecisionNotification(LeaveRequest leaveRequest) async {
    try {
      // Get employee details
      final employee = await _getEmployeeById(leaveRequest.employeeId);
      if (employee == null) {
        print('❌ Employee not found for ID: ${leaveRequest.employeeId}');
        return;
      }

      final isApproved = leaveRequest.hodApproval == 'approved';
      final notificationType = isApproved ? 'hod_approval' : 'hod_rejection';
      final icon = isApproved ? '👔' : '❌';
      final statusText = isApproved ? 'Approved' : 'Not Approved';
      final comments = leaveRequest.hodComments ?? '';
      
      final title = '$icon HOD $statusText';
      final message = isApproved 
          ? 'Your ${leaveRequest.leaveType} leave request for ${leaveRequest.totalDays} days has been reviewed and approved by the Head of Department.${comments.isNotEmpty ? '\n\nHOD Comments: $comments' : ''}'
          : 'Your ${leaveRequest.leaveType} leave request for ${leaveRequest.totalDays} days has been reviewed and not approved by the Head of Department.${comments.isNotEmpty ? '\n\nHOD Comments: $comments' : ''}';

      final notification = NotificationModel(
        id: '${DateTime.now().millisecondsSinceEpoch}_${leaveRequest.id}_hod',
        title: title,
        message: message,
        type: notificationType,
        timestamp: DateTime.now(),
        recipientId: leaveRequest.employeeId,
        leaveRequestId: leaveRequest.id,
        isRead: false,
        data: {
          'leaveType': leaveRequest.leaveType,
          'totalDays': leaveRequest.totalDays,
          'decidedBy': 'Head of Department',
          'isApproved': isApproved,
          'hodComments': comments,
          'status': leaveRequest.status,
          'approvalLevel': 'hod',
        },
      );

      await FirebaseFirestore.instance
          .collection('notifications')
          .doc(notification.id)
          .set(notification.toFirestore());
      
      print('💾 HOD decision notification saved to Firestore: ${notification.id}');

      // Send email notification to employee
      await sendNotificationEmail(
        toEmail: employee.email,
        employeeName: '${employee.firstName} ${employee.lastName}',
        subject: title,
        message: message,
        notificationType: notificationType,
      );

      print('📢 Created HOD decision notification for employee: ${employee.email}');
      print('💬 HOD decision: $statusText');
    } catch (e) {
      print('❌ Error creating HOD decision notification: $e');
    }
  }

  static Future<void> _createFinalDecisionNotification(LeaveRequest leaveRequest) async {
    try {
      // Get employee details
      final employee = await _getEmployeeById(leaveRequest.employeeId);
      if (employee == null) {
        print('❌ Employee not found for ID: ${leaveRequest.employeeId}');
        return;
      }

      final isApproved = leaveRequest.status.toLowerCase() == 'approved';
      final notificationType = isApproved ? 'leave_approval' : 'leave_rejection';
      final icon = isApproved ? '🎉' : '😔';
      final statusText = isApproved ? 'Fully Approved' : 'Final Decision';
      
      final title = '$icon Leave Request $statusText';
      final message = isApproved 
          ? 'Great news! Your ${leaveRequest.leaveType} leave request for ${leaveRequest.totalDays} days has been fully approved by both Supervisor and Head of Department. Your leave is now confirmed.'
          : 'Your ${leaveRequest.leaveType} leave request for ${leaveRequest.totalDays} days has not been approved. Please check with your Supervisor or HOD for more details.';

      final notification = NotificationModel(
        id: '${DateTime.now().millisecondsSinceEpoch}_${leaveRequest.id}_final',
        title: title,
        message: message,
        type: notificationType,
        timestamp: DateTime.now(),
        recipientId: leaveRequest.employeeId,
        leaveRequestId: leaveRequest.id,
        isRead: false,
        data: {
          'leaveType': leaveRequest.leaveType,
          'totalDays': leaveRequest.totalDays,
          'decidedBy': 'Management',
          'isApproved': isApproved,
          'status': leaveRequest.status,
          'approvalLevel': 'final',
        },
      );

      await FirebaseFirestore.instance
          .collection('notifications')
          .doc(notification.id)
          .set(notification.toFirestore());
      
      print('💾 Final decision notification saved to Firestore: ${notification.id}');

      // Send email notification to employee
      await sendNotificationEmail(
        toEmail: employee.email,
        employeeName: '${employee.firstName} ${employee.lastName}',
        subject: title,
        message: message,
        notificationType: notificationType,
      );

      print('📢 Created final decision notification for employee: ${employee.email}');
      print('💬 Final decision: $statusText');
    } catch (e) {
      print('❌ Error creating final decision notification: $e');
    }
  }

  static Future<List<Employee>> _getSupervisorsForDepartment(String department) async {
    try {
      final query = await FirebaseFirestore.instance
          .collection('employees')
          .where('Department', isEqualTo: department)
          .where('Role', whereIn: ['manager', 'supervisor', 'hod', 'director'])
          .get();

      return query.docs.map((doc) {
        return Employee.fromFirestore(doc.data(), doc.id);
      }).toList();
    } catch (e) {
      print('❌ Error fetching supervisors: $e');
      return [];
    }
  }

  static Future<Employee?> _getEmployeeById(String employeeId) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('employees')
          .doc(employeeId)
          .get();

      if (doc.exists) {
        return Employee.fromFirestore(doc.data()!, doc.id);
      }
      return null;
    } catch (e) {
      print('❌ Error fetching employee: $e');
      return null;
    }
  }

  // Get notifications for an employee
  static Stream<List<NotificationModel>> getNotificationsForEmployee(String employeeId) {
    try {
      return FirebaseFirestore.instance
          .collection('notifications')
          .where('recipientId', isEqualTo: employeeId)
          .orderBy('timestamp', descending: true)
          .snapshots()
          .map((snapshot) {
            print('📱 Loading ${snapshot.docs.length} notifications for employee: $employeeId');
            return snapshot.docs
                .map((doc) => NotificationModel.fromFirestore(doc.data(), doc.id))
                .toList();
          });
    } catch (e) {
      print('❌ Error getting notifications stream: $e');
      return Stream.value([]);
    }
  }

  // Get unread notifications count
  static Stream<int> getUnreadCount(String employeeId) {
    try {
      return FirebaseFirestore.instance
          .collection('notifications')
          .where('recipientId', isEqualTo: employeeId)
          .where('isRead', isEqualTo: false)
          .snapshots()
          .map((snapshot) {
            print('🔍 Checking unread count for $employeeId: ${snapshot.docs.length}');
            return snapshot.docs.length;
          });
    } catch (e) {
      print('❌ Error getting unread count: $e');
      return Stream.value(0);
    }
  }

  // Mark notification as read
  static Future<void> markAsRead(String notificationId) async {
    try {
      await FirebaseFirestore.instance
          .collection('notifications')
          .doc(notificationId)
          .update({
        'isRead': true,
        'readAt': FieldValue.serverTimestamp(),
      });
      print('✅ Marked notification as read: $notificationId');
    } catch (e) {
      print('❌ Error marking notification as read: $e');
    }
  }

  // Mark all notifications as read for an employee
  static Future<void> markAllAsRead(String employeeId) async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('notifications')
          .where('recipientId', isEqualTo: employeeId)
          .where('isRead', isEqualTo: false)
          .get();

      final batch = FirebaseFirestore.instance.batch();
      for (final doc in snapshot.docs) {
        batch.update(doc.reference, {
          'isRead': true,
          'readAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
      print('✅ Marked all notifications as read for employee: $employeeId');
    } catch (e) {
      print('❌ Error marking all notifications as read: $e');
    }
  }

  // Clean up subscription when app closes
  static void dispose() {
    _leaveRequestsSubscription?.cancel();
    _leaveRequestsSubscription = null;
  }
}
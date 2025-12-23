import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;

class EmailService {
  // Resend.com configuration
  static const String _resendApiKey = 're_BAWosfBW_JHSkA7VyQqfMCwNcKqj2KzqD';
  static const String _fromEmail = 'onboarding@resend.dev'; // Resend test domain
  // For production, use your own domain: 'noreply@yourcompany.com'

  static Future<EmailResult> sendLeaveSubmissionConfirmation({
    required String toEmail,
    required String employeeName,
    required String leaveType,
    required DateTime startDate,
    required DateTime endDate,
    required int totalDays,
    required String reason,
  }) async {
    print('📧 Attempting to send confirmation email to: $toEmail');
    print('🔑 Using Resend API key: ${_resendApiKey.substring(0, 10)}...');
    
    try {
      final response = await http.post(
        Uri.parse('https://api.resend.com/emails'),
        headers: {
          'Authorization': 'Bearer $_resendApiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'from': 'LeavePulse <$_fromEmail>',
          'to': [toEmail],
          'subject': 'Leave Application Submitted Successfully',
          'html': _buildEmailHtml(
            employeeName: employeeName,
            leaveType: leaveType,
            startDate: startDate,
            endDate: endDate,
            totalDays: totalDays,
            reason: reason,
          ),
        }),
      ).timeout(const Duration(seconds: 15));

      print('📧 Resend API Response: ${response.statusCode}');
      print('📧 Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        print('✅ Email sent successfully via Resend. ID: ${responseData['id']}');
        return EmailResult(
          success: true, 
          provider: 'Resend', 
          message: 'Email sent successfully. ID: ${responseData['id']}'
        );
      } else {
        final errorData = jsonDecode(response.body);
        print('❌ Resend failed: ${response.statusCode} - ${errorData['message']}');
        return EmailResult(
          success: false, 
          provider: 'Resend', 
          message: 'Failed to send email: ${errorData['message']}'
        );
      }
    } catch (e) {
      print('❌ Resend error: $e');
      return EmailResult(
        success: false, 
        provider: 'Resend', 
        message: e.toString()
      );
    }
  }

  static String _buildEmailHtml({
    required String employeeName,
    required String leaveType,
    required DateTime startDate,
    required DateTime endDate,
    required int totalDays,
    required String reason,
  }) {
    return '''
<!DOCTYPE html>
<html>
<head>
    <meta charset="utf-8">
    <style>
        body { 
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif; 
            line-height: 1.6; 
            color: #333; 
            margin: 0; 
            padding: 0; 
            background-color: #f7fafc;
        }
        .container { 
            max-width: 600px; 
            margin: 0 auto; 
            background: white;
            border-radius: 10px;
            overflow: hidden;
            box-shadow: 0 4px 6px rgba(0, 0, 0, 0.1);
        }
        .header { 
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%); 
            color: white; 
            padding: 30px 20px; 
            text-align: center; 
        }
        .header h1 {
            margin: 0;
            font-size: 24px;
            font-weight: 600;
        }
        .content { 
            padding: 30px; 
        }
        .details { 
            background: #f8f9fa; 
            padding: 20px; 
            border-radius: 8px; 
            margin: 20px 0; 
            border-left: 4px solid #667eea; 
        }
        .detail-item {
            margin-bottom: 10px;
            display: flex;
        }
        .detail-label {
            font-weight: 600;
            min-width: 120px;
            color: #4a5568;
        }
        .detail-value {
            color: #2d3748;
            flex: 1;
        }
        .footer { 
            text-align: center; 
            margin-top: 30px; 
            color: #718096; 
            font-size: 12px; 
            padding: 20px;
            border-top: 1px solid #e2e8f0;
        }
        .success-badge {
            background: #48bb78;
            color: white;
            padding: 8px 16px;
            border-radius: 20px;
            font-size: 14px;
            font-weight: 600;
            display: inline-block;
            margin-bottom: 20px;
        }
        .note {
            background: #fffaf0;
            border: 1px solid #fed7d7;
            padding: 15px;
            border-radius: 8px;
            margin: 15px 0;
            font-size: 14px;
        }
    </style>
</head>
<body>
    <div class="container">
        <div class="header">
            <h1>Leave Application Submitted</h1>
        </div>
        <div class="content">
            <div class="success-badge">✓ SUCCESSFULLY SUBMITTED</div>
            
            <p>Dear <strong>$employeeName</strong>,</p>
            <p>Your leave application has been submitted successfully and is now pending approval.</p>
            
            <div class="details">
                <h3 style="margin-top: 0; color: #2d3748;">Application Details:</h3>
                <div class="detail-item">
                    <span class="detail-label">Leave Type:</span>
                    <span class="detail-value">$leaveType</span>
                </div>
                <div class="detail-item">
                    <span class="detail-label">Start Date:</span>
                    <span class="detail-value">${_formatDateForEmail(startDate)}</span>
                </div>
                <div class="detail-item">
                    <span class="detail-label">End Date:</span>
                    <span class="detail-value">${_formatDateForEmail(endDate)}</span>
                </div>
                <div class="detail-item">
                    <span class="detail-label">Total Days:</span>
                    <span class="detail-value">$totalDays days (${totalDays * 8} working hours)</span>
                </div>
                <div class="detail-item">
                    <span class="detail-label">Reason:</span>
                    <span class="detail-value">$reason</span>
                </div>
            </div>
            
            <p><strong>Next Steps:</strong></p>
            <ul style="color: #4a5568;">
                <li>Your application will be reviewed by your manager</li>
                <li>You will receive another email once it's approved or rejected</li>
                <li>You can check the status in your LeavePulse dashboard</li>
            </ul>
            
            <div class="note">
                <strong>Note:</strong> This email is sent from a test domain. In production, emails will come from your company's official domain.
            </div>
            
            <p>If you have any questions, please contact HR department.</p>
            
            <p>Best regards,<br><strong>LeavePulse Team</strong></p>
        </div>
        <div class="footer">
            <p>This is an automated message. Please do not reply to this email.</p>
            <p>© ${DateTime.now().year} LeavePulse. All rights reserved.</p>
        </div>
    </div>
</body>
</html>
''';
  }

  static String _formatDateForEmail(DateTime date) {
    return '${date.day} ${_getMonthName(date.month)} ${date.year}';
  }

  static String _getMonthName(int month) {
    const months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
    return months[month - 1];
  }
}

class EmailResult {
  final bool success;
  final String provider;
  final String message;

  EmailResult({
    required this.success,
    required this.provider,
    required this.message,
  });
}
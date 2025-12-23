import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../viewmodels/approval_viewmodel.dart';
import '../models/leave_request.dart';
import '../models/employee.dart';

class ApprovalScreen extends StatefulWidget {
  final LeaveRequest request;
  final Employee approver;
  const ApprovalScreen({super.key, required this.request, required this.approver});

  @override
  _ApprovalScreenState createState() => _ApprovalScreenState();
}

class _ApprovalScreenState extends State<ApprovalScreen> {
  final _commentsController = TextEditingController();

  @override
  void dispose() {
    _commentsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => ApprovalViewModel(widget.request, widget.approver),
      child: Scaffold(
        appBar: AppBar(
          title: Text('Leave Approval - ${_getRoleDisplayName(widget.approver.role)}'),
          backgroundColor: _getRoleColor(widget.approver.role),
          foregroundColor: Colors.white,
          leading: IconButton(
            icon: Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: Consumer<ApprovalViewModel>(
          builder: (context, viewModel, child) {
            return Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    _getRoleColor(widget.approver.role).withOpacity(0.1),
                    Colors.grey[100]!,
                  ],
                ),
              ),
              child: Padding(
                padding: EdgeInsets.all(16),
                child: ListView(
                  children: [
                    // Leave Application Details Card
                    Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.description, color: Colors.blue, size: 24),
                                SizedBox(width: 8),
                                Text(
                                  'Leave Application Details',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey[800],
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 16),
                            _buildDetailRow('Employee', widget.request.employeeName),
                            _buildDetailRow('Department', widget.request.department),
                            _buildDetailRow('Leave Type', widget.request.leaveType),
                            _buildDetailRow(
                              'Start Date',
                              '${widget.request.startDate.day}/${widget.request.startDate.month}/${widget.request.startDate.year}',
                            ),
                            _buildDetailRow(
                              'End Date',
                              '${widget.request.endDate.day}/${widget.request.endDate.month}/${widget.request.endDate.year}',
                            ),
                            _buildDetailRow('Total Days', '${widget.request.totalDays} days'),
                            _buildDetailRow('Reason', _getSanitizedReason(widget.request.reason)),
                            _buildDetailRow('Status', widget.request.status.toUpperCase()),
                          ],
                        ),
                      ),
                    ),
                    
                    SizedBox(height: 16),

                    // Approval Status Card
                    Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.verified_user, color: Colors.orange, size: 24),
                                SizedBox(width: 8),
                                Text(
                                  'Approval Status',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey[800],
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 12),
                            _buildApprovalStatus(
                              'Supervisor',
                              widget.request.supervisorApproval ?? 'pending',
                              widget.request.supervisorComments,
                            ),
                            SizedBox(height: 8),
                            _buildApprovalStatus(
                              'HOD',
                              widget.request.hodApproval ?? 'pending',
                              widget.request.hodComments,
                            ),
                          ],
                        ),
                      ),
                    ),

                    SizedBox(height: 16),

                    // Attachment Section - Show if there's any attachment info
                    if (_hasAttachmentInfo(widget.request))
                      _buildAttachmentSection(viewModel),

                    SizedBox(height: 16),

                    // Decision Section
                    if (_canApprove(widget.request, widget.approver))
                      _buildDecisionSection(viewModel)
                    else
                      _buildStatusMessage(viewModel),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildDecisionSection(ApprovalViewModel viewModel) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Your Decision as ${_getRoleDisplayName(widget.approver.role)}',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.grey[800],
              ),
            ),
            SizedBox(height: 12),
            
            // Decision Radio Buttons
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey[300]!),
                borderRadius: BorderRadius.circular(8),
                color: Colors.grey[50],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildDecisionOption('approved', 'Approve', Colors.green, Icons.check_circle, viewModel),
                  _buildDecisionOption('rejected', 'Reject', Colors.red, Icons.cancel, viewModel),
                ],
              ),
            ),
            
            SizedBox(height: 16),
            
            // Comments Section
            Text(
              'Comments (optional)',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.grey[700],
              ),
            ),
            SizedBox(height: 8),
            TextFormField(
              controller: _commentsController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Enter your comments here...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                filled: true,
                fillColor: Colors.grey[50],
              ),
            ),
            
            SizedBox(height: 16),
            
            // Submit Button
            ElevatedButton(
              onPressed: viewModel.isSubmitting ? null : () => _submitDecision(viewModel),
              style: ElevatedButton.styleFrom(
                minimumSize: Size(double.infinity, 50),
                backgroundColor: _getRoleColor(widget.approver.role),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: viewModel.isSubmitting
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        ),
                        SizedBox(width: 12),
                        Text(
                          'Submitting...',
                          style: TextStyle(fontSize: 16, color: Colors.white),
                        ),
                      ],
                    )
                  : Text(
                      'Submit Decision',
                      style: TextStyle(fontSize: 16, color: Colors.white),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusMessage(ApprovalViewModel viewModel) {
    return Card(
      color: Colors.grey[50],
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Center(
          child: Column(
            children: [
              Icon(
                _getStatusIcon(widget.request.status),
                color: _getStatusColor(widget.request.status),
                size: 48,
              ),
              SizedBox(height: 12),
              Text(
                _getApprovalMessage(widget.request, widget.approver),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: _getStatusColor(widget.request.status),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDecisionOption(String value, String label, Color color, IconData icon, ApprovalViewModel viewModel) {
    return GestureDetector(
      onTap: () => viewModel.setDecision(value),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: viewModel.decision == value ? color.withOpacity(0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: viewModel.decision == value ? color : Colors.grey[300]!,
            width: viewModel.decision == value ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: viewModel.decision == value ? color : Colors.grey[500],
              size: 20,
            ),
            SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: viewModel.decision == value ? color : Colors.grey[700],
                fontWeight: viewModel.decision == value ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAttachmentSection(ApprovalViewModel viewModel) {
    final hasDownloadableAttachment = _hasDownloadableAttachment(widget.request);
    final hasFailedAttachment = _hasFailedAttachment(widget.request);

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  hasDownloadableAttachment ? Icons.attach_file : Icons.error_outline, 
                  color: hasDownloadableAttachment ? Colors.blue : Colors.orange, 
                  size: 24
                ),
                SizedBox(width: 8),
                Text(
                  hasDownloadableAttachment ? 'Attached Document' : 'Attachment Issue',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[800],
                  ),
                ),
              ],
            ),
            SizedBox(height: 12),
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border.all(
                  color: hasDownloadableAttachment ? Colors.blue.withOpacity(0.3) : Colors.orange.withOpacity(0.3)
                ),
                borderRadius: BorderRadius.circular(8),
                color: hasDownloadableAttachment ? Colors.blue.withOpacity(0.05) : Colors.orange.withOpacity(0.05),
              ),
              child: Row(
                children: [
                  // File Icon
                  Container(
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: hasDownloadableAttachment ? Colors.blue.withOpacity(0.1) : Colors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      _getFileIcon(widget.request.attachmentName?.split('.').last),
                      color: hasDownloadableAttachment ? Colors.blue : Colors.orange,
                      size: 32,
                    ),
                  ),
                  SizedBox(width: 16),
                  
                  // File Details
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.request.attachmentName ?? 'Supporting Document',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: hasDownloadableAttachment ? Colors.blue.shade800 : Colors.orange.shade800,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: 6),
                        if (widget.request.attachmentSize != null)
                          Text(
                            'Size: ${widget.request.attachmentSize}',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 12,
                            ),
                          ),
                        if (hasFailedAttachment) ...[
                          SizedBox(height: 4),
                          Text(
                            'Upload failed - file not available for download',
                            style: TextStyle(
                              color: Colors.orange,
                              fontSize: 11,
                            ),
                          ),
                        ],
                        if (viewModel.isDownloading) ...[
                          SizedBox(height: 8),
                          Row(
                            children: [
                              SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
                                ),
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Downloading...',
                                style: TextStyle(
                                  color: Colors.blue,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  
                  // Download Button - Only show if file is downloadable
                  if (hasDownloadableAttachment)
                    ElevatedButton.icon(
                      onPressed: viewModel.isDownloading ? null : () {
                        viewModel.downloadAttachment(widget.request.attachmentPath!, context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                      icon: Icon(Icons.download, size: 20),
                      label: Text('Download'),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
              ),
            ),
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: TextStyle(color: Colors.grey[800]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildApprovalStatus(String role, String status, String? comments) {
    Color statusColor = status == 'approved'
        ? Colors.green
        : status == 'rejected'
            ? Colors.red
            : Colors.orange;

    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(8),
        color: Colors.grey[50],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 100,
                child: Text(
                  '$role:',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[700],
                  ),
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: statusColor),
                ),
                child: Text(
                  status.toUpperCase(),
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          if (comments != null && comments.isNotEmpty) ...[
            SizedBox(height: 8),
            Text(
              'Comments: $comments',
              style: TextStyle(
                color: Colors.grey[700],
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _submitDecision(ApprovalViewModel viewModel) async {
    if (viewModel.decision.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please select a decision (Approve or Reject)'),
          backgroundColor: Colors.red,
        )
      );
      return;
    }

    await viewModel.submitDecision(
      _commentsController.text,
      context,
    );
  }

  // FIXED: Check if there's any attachment information
  bool _hasAttachmentInfo(LeaveRequest request) {
    return request.attachmentName != null && request.attachmentName!.isNotEmpty;
  }

  // FIXED: Check if attachment is downloadable (has URL)
  bool _hasDownloadableAttachment(LeaveRequest request) {
    return request.attachmentPath != null && 
           request.attachmentPath!.isNotEmpty;
  }

  // FIXED: Check if attachment failed to upload
  bool _hasFailedAttachment(LeaveRequest request) {
    return request.attachmentName != null && 
           request.attachmentName!.isNotEmpty && 
           (request.attachmentPath == null || request.attachmentPath!.isEmpty);
  }

  bool _canApprove(LeaveRequest request, Employee approver) {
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

  String _getSanitizedReason(String reason) {
    if (reason.length > 100) {
      return '${reason.substring(0, 100)}...';
    }
    return reason;
  }

  String _getRoleDisplayName(String role) {
    switch (role.toLowerCase()) {
      case 'supervisor': return 'SUPERVISOR';
      case 'hod': return 'HOD';
      default: return role.toUpperCase();
    }
  }

  String _getApprovalMessage(LeaveRequest request, Employee approver) {
    if (request.status.toLowerCase() == 'approved') return 'Approved';
    if (request.status.toLowerCase() == 'rejected') return 'Rejected';
    if (request.status.toLowerCase() == 'cancelled') return 'Cancelled';
    
    if (!_canApprove(request, approver)) {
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

  Color _getRoleColor(String role) {
    switch (role.toLowerCase()) {
      case 'supervisor': return Colors.green;
      case 'hod': return Colors.orange;
      default: return Colors.blue;
    }
  }

  Color _getStatusColor(String status) {
    return status.toLowerCase() == 'approved'
        ? Colors.green
        : status.toLowerCase() == 'rejected'
            ? Colors.red
            : Colors.orange;
  }

  IconData _getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'approved': return Icons.check_circle;
      case 'rejected': return Icons.cancel;
      case 'cancelled': return Icons.block;
      default: return Icons.pending;
    }
  }

  IconData _getFileIcon(String? extension) {
    switch (extension?.toLowerCase()) {
      case 'pdf': return Icons.picture_as_pdf;
      case 'doc': case 'docx': return Icons.description;
      case 'jpg': case 'jpeg': case 'png': return Icons.image;
      default: return Icons.insert_drive_file;
    }
  }
}
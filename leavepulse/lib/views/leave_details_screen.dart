import 'package:flutter/material.dart';
import 'package:leavepulse/utils/app_colors.dart';
import 'package:leavepulse/viewmodels/leave_details_viewmodel.dart.dart';
import 'package:provider/provider.dart';
import 'package:leavepulse/routes/app_router.dart';
import 'package:leavepulse/services/leave_service.dart';
import 'package:leavepulse/services/supabase_storage_service.dart';
 import 'package:leavepulse/models/leave_request.dart';
import 'package:leavepulse/models/employee.dart';

class LeaveDetailsScreen extends StatefulWidget {
  final LeaveRequest request;
  final Employee employee;
  const LeaveDetailsScreen({
    super.key,
    required this.request,
    required this.employee,
  });

  @override
  _LeaveDetailsScreenState createState() => _LeaveDetailsScreenState();
}

class _LeaveDetailsScreenState extends State<LeaveDetailsScreen> {
  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => LeaveDetailsViewModel(widget.request),
      child: Scaffold(
        backgroundColor: Color(0xFFF8FAFC),
        appBar: _buildAppBar(),
        body: Consumer<LeaveDetailsViewModel>(
          builder: (context, viewModel, child) {
            return Column(
              children: [
                _buildStatusHeader(viewModel),
                Expanded(
                  child: SingleChildScrollView(
                    physics: BouncingScrollPhysics(),
                    padding: EdgeInsets.all(20),
                    child: Column(
                      children: [
                        _buildApplicationInfoCard(),
                        SizedBox(height: 20),
                        _buildAttachmentSection(viewModel),
                        SizedBox(height: 20),
                        _buildApprovalStatusSection(),
                        SizedBox(height: 28),
                        _buildActionButtons(viewModel),
                        SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: Text(
        'Leave Details',
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.background,
          letterSpacing: -0.5,
        ),
      ),
      backgroundColor: AppColors.primary,
      foregroundColor: AppColors.background,
      elevation: 0,
      shadowColor: Colors.black.withOpacity(0.05),
      centerTitle: false,
      leading: Container(
        margin: EdgeInsets.only(left: 8),
        child: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, 
                    color: Color(0xFF64748B), size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      actions: [
        Consumer<LeaveDetailsViewModel>(
          builder: (context, viewModel, child) {
            return Container(
              margin: EdgeInsets.only(right: 8),
              child: IconButton(
                icon: Container(
                  padding: EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Color(0xFF3B82F6).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.download_rounded, 
                            color: AppColors.background, size: 20),
                ),
                onPressed: () => _showDownloadOptions(context, viewModel),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildStatusHeader(LeaveDetailsViewModel viewModel) {
    final status = widget.request.status;
    final statusColor = _getStatusColor(status);
    final statusData = _getStatusData(status);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            statusColor.withOpacity(0.08),
            statusColor.withOpacity(0.03),
          ],
        ),
        border: Border(
          bottom: BorderSide(color: statusColor.withOpacity(0.1), width: 1),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(statusData['icon'], 
                      color: statusColor, size: 28),
          ),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  statusData['title'],
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B),
                    letterSpacing: -0.5,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  statusData['subtitle'],
                  style: TextStyle(
                    fontSize: 14,
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          _buildStatusPill(status, statusColor),
        ],
      ),
    );
  }

  Widget _buildStatusPill(String status, Color color) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: color,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildApplicationInfoCard() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Color(0xFF000000).withOpacity(0.05),
            blurRadius: 20,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: EdgeInsets.all(24),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: Color(0xFFF1F5F9), width: 1),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Color(0xFF3B82F6).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.description_outlined, 
                            color: Color(0xFF3B82F6), size: 24),
                ),
                SizedBox(width: 12),
                Text(
                  'Application Information',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B),
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
          ),
          // Content
          Padding(
            padding: EdgeInsets.all(24),
            child: _buildInfoGrid(),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoGrid() {
    final items = [
      _buildInfoItem('Employee', widget.request.employeeName, 
                    Icons.person_outline, 0),
      _buildInfoItem('Department', widget.request.department, 
                    Icons.business_outlined, 1),
      _buildInfoItem('Leave Type', widget.request.leaveType, 
                    _getLeaveTypeIcon(widget.request.leaveType), 2),
      _buildInfoItem('Start Date', _formatDate(widget.request.startDate), 
                    Icons.calendar_today_outlined, 3),
      _buildInfoItem('End Date', _formatDate(widget.request.endDate), 
                    Icons.event_outlined, 4),
      _buildInfoItem('Duration', '${widget.request.totalDays} days • ${widget.request.totalDays * 8} hours', 
                    Icons.access_time_outlined, 5),
      _buildInfoItem('Applied Date', _formatDate(widget.request.appliedDate), 
                    Icons.date_range_outlined, 6),
      _buildInfoItem('Reason', widget.request.reason, 
                    Icons.notes_outlined, 7, isLast: true),
    ];

    return Column(
      children: items,
    );
  }

  Widget _buildInfoItem(String label, String value, IconData icon, int index, 
                       {bool isLast = false}) {
    return AnimatedContainer(
      duration: Duration(milliseconds: 200 + (index * 50)),
      curve: Curves.easeOut,
      padding: EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        border: isLast ? null : Border(
          bottom: BorderSide(color: Color(0xFFF1F5F9), width: 1),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Color(0xFFE2E8F0)),
            ),
            child: Icon(icon, size: 18, color: Color(0xFF64748B)),
          ),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 16,
                    color: Color(0xFF1E293B),
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAttachmentSection(LeaveDetailsViewModel viewModel) {
    if (!widget.request.hasAttachment) {
      return SizedBox.shrink();
    }

    final hasSuccessful = widget.request.hasSuccessfulAttachment;
    final hasFailed = widget.request.hasFailedAttachment;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Color(0xFF000000).withOpacity(0.05),
            blurRadius: 20,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: EdgeInsets.all(24),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: Color(0xFFF1F5F9), width: 1),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Color(0xFFF59E0B).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.attach_file, 
                            color: Color(0xFFF59E0B), size: 24),
                ),
                SizedBox(width: 12),
                Text(
                  'Attached Document',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B),
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
          ),
          // Content
          Padding(
            padding: EdgeInsets.all(24),
            child: _buildAttachmentCard(viewModel, hasSuccessful, hasFailed),
          ),
        ],
      ),
    );
  }

  Widget _buildAttachmentCard(LeaveDetailsViewModel viewModel, 
                             bool hasSuccessful, bool hasFailed) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: hasSuccessful && !viewModel.isDownloading && 
               widget.request.attachmentPath != null
            ? () => _downloadAttachment(viewModel)
            : null,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: hasSuccessful 
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFFF0F9FF),
                      Color(0xFFE0F2FE),
                    ],
                  )
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFFFFFBEB),
                      Color(0xFFFEF3C7),
                    ],
                  ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: hasSuccessful ? Color(0xFFBAE6FD) : Color(0xFFFED7AA),
            ),
          ),
          child: Row(
            children: [
              // File Icon
              Container(
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Icon(
                  _getFileIcon(widget.request.attachmentName?.split('.').last),
                  color: hasSuccessful ? Color(0xFF3B82F6) : Color(0xFFF59E0B),
                  size: 32,
                ),
              ),
              SizedBox(width: 16),
              // File Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.request.attachmentName ?? 'Document',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 8),
                    if (hasSuccessful) ...[
                      Text(
                        widget.request.attachmentSize != null
                            ? _getReadableFileSize(widget.request.attachmentSize!)
                            : 'Ready to download',
                        style: TextStyle(
                          fontSize: 14,
                          color: Color(0xFF64748B),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ] else if (hasFailed) ...[
                      Text(
                        'Upload failed - File not available',
                        style: TextStyle(
                          fontSize: 14,
                          color: Color(0xFFDC2626),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    if (viewModel.isDownloading) ...[
                      SizedBox(height: 12),
                      LinearProgressIndicator(
                        backgroundColor: Color(0xFFE2E8F0),
                        valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF3B82F6)),
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(width: 16),
              // Action Icon
              if (viewModel.isDownloading)
                SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF3B82F6)),
                  ),
                )
              else if (hasSuccessful)
                Container(
                  padding: EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Color(0xFF3B82F6).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.download_rounded, 
                            color: Color(0xFF3B82F6), size: 24),
                )
              else
                Container(
                  padding: EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Color(0xFFDC2626).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.error_outline, 
                            color: Color(0xFFDC2626), size: 24),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildApprovalStatusSection() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Color(0xFF000000).withOpacity(0.05),
            blurRadius: 20,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: EdgeInsets.all(24),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: Color(0xFFF1F5F9), width: 1),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Color(0xFF10B981).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.verified_outlined, 
                            color: Color(0xFF10B981), size: 24),
                ),
                SizedBox(width: 12),
                Text(
                  'Approval Status',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B),
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
          ),
          // Content
          Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              children: [
                _buildApprovalCard(
                  'Supervisor',
                  widget.request.supervisorApproval ?? 'pending',
                  widget.request.supervisorComments,
                  Icons.supervisor_account_outlined,
                  0,
                ),
                SizedBox(height: 16),
                _buildApprovalCard(
                  'HOD',
                  widget.request.hodApproval ?? 'pending',
                  widget.request.hodComments,
                  Icons.manage_accounts_outlined,
                  1,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildApprovalCard(String role, String status, String? comments, 
                           IconData icon, int index) {
    final statusColor = _getApprovalStatusColor(status);
    final statusData = _getApprovalStatusData(status);
    
    return AnimatedContainer(
      duration: Duration(milliseconds: 300 + (index * 100)),
      curve: Curves.easeOut,
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 20, color: statusColor),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  role,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                  ),
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: statusColor.withOpacity(0.2)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusData['icon'], size: 14, color: statusColor),
                    SizedBox(width: 6),
                    Text(
                      status.toUpperCase(),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: statusColor,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (comments != null && comments.isNotEmpty) ...[
            SizedBox(height: 16),
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.chat_bubble_outline, 
                          size: 16, color: Color(0xFF64748B)),
                      SizedBox(width: 8),
                      Text(
                        'Comments',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  Text(
                    comments,
                    style: TextStyle(
                      fontSize: 15,
                      color: Color(0xFF1E293B),
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActionButtons(LeaveDetailsViewModel viewModel) {
    return Column(
      children: [
        if (widget.employee.role != 'employee' &&
            widget.request.status == 'pending' &&
            _canApprove(widget.request, widget.employee))
          _buildActionButton(
            'Review & Make Decision',
            Color(0xFF3B82F6),
            Icons.gavel_rounded,
            () async {
              await AppRoutes.pushNamed(
                context,
                AppRoutes.approval,
                arguments: {
                  'request': widget.request,
                  'approver': widget.employee,
                },
              );
              viewModel.refreshRequest(widget.request);
            },
          ),
        if (widget.employee.role == 'employee' && widget.request.canCancel) ...[
          SizedBox(height: 12),
          _buildActionButton(
            'Cancel Leave Request',
            Color(0xFFEF4444),
            Icons.cancel_outlined,
            () {
              _showCancelDialog(context, widget.request);
            },
          ),
        ],
      ],
    );
  }

  Widget _buildActionButton(String text, Color color, IconData icon, 
                           VoidCallback onPressed) {
    return Container(
      width: double.infinity,
      height: 58,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.2),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          padding: EdgeInsets.symmetric(horizontal: 24),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 22),
            SizedBox(width: 12),
            Text(
              text,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDownloadOptions(BuildContext context, LeaveDetailsViewModel viewModel) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          margin: EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag handle
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              SizedBox(height: 16),
              // Content
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0xFF000000).withOpacity(0.1),
                      blurRadius: 30,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(height: 24),
                    Text(
                      'Download Options',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                        letterSpacing: -0.5,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Choose how you want to export this leave request',
                      style: TextStyle(
                        fontSize: 14,
                        color: Color(0xFF64748B),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(height: 24),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        children: [
                          _buildDownloadOption(
                            'Download Details as Text',
                            Icons.text_snippet_outlined,
                            Color(0xFF3B82F6),
                            'Export all details as text file',
                            () => viewModel.downloadAsText(widget.request),
                          ),
                          SizedBox(height: 12),
                          _buildDownloadOption(
                            'Download Attachment',
                            Icons.attach_file,
                            Color(0xFF10B981),
                            'Download the attached document',
                            () {
                              Navigator.pop(context);
                              if (widget.request.hasSuccessfulAttachment) {
                                _downloadAttachment(viewModel);
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('No attachment available for download'),
                                    backgroundColor: Color(0xFFEF4444),
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                );
                              }
                            },
                          ),
                          SizedBox(height: 12),
                          _buildDownloadOption(
                            'Share Details',
                            Icons.share_outlined,
                            Color(0xFFF59E0B),
                            'Share via other apps',
                            () => viewModel.shareDetails(widget.request),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 24),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(color: Color(0xFFF1F5F9), width: 1),
                        ),
                      ),
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Color(0xFF64748B),
                          side: BorderSide(color: Color(0xFFE2E8F0)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: EdgeInsets.symmetric(vertical: 16),
                          minimumSize: Size(double.infinity, 0),
                        ),
                        child: Text(
                          'Cancel',
                          style: TextStyle(
                            fontSize: 16, 
                            fontWeight: FontWeight.w600
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDownloadOption(String title, IconData icon, Color color, 
                             String subtitle, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: color.withOpacity(0.03),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withOpacity(0.1)),
          ),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 14,
                        color: Color(0xFF64748B),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, 
                  color: Color(0xFF94A3B8), size: 24),
            ],
          ),
        ),
      ),
    );
  }

  // Enhanced download method
  void _downloadAttachment(LeaveDetailsViewModel viewModel) async {
    try {
      // Show loading
      viewModel.setDownloading(true);
      
      // Use the enhanced download method
      await LeaveService.downloadLeaveAttachment(widget.request);
      
      // Show success
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ File downloaded successfully!'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 3),
        ),
      );
    } catch (e) {
      // Show specific error message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ ${e.toString()}'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 5),
        ),
      );
    } finally {
      viewModel.setDownloading(false);
    }
  }

  // Enhanced helper methods with better status data
  Map<String, dynamic> _getStatusData(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return {
          'title': 'Leave Approved',
          'subtitle': 'Your request has been approved',
          'icon': Icons.check_circle_outline,
        };
      case 'rejected':
        return {
          'title': 'Leave Rejected',
          'subtitle': 'Your request has been rejected',
          'icon': Icons.cancel_outlined,
        };
      case 'cancelled':
        return {
          'title': 'Leave Cancelled',
          'subtitle': 'This request has been cancelled',
          'icon': Icons.block_outlined,
        };
      case 'pending':
        return {
          'title': 'Pending Approval',
          'subtitle': 'Waiting for supervisor review',
          'icon': Icons.pending_outlined,
        };
      case 'processing':
        return {
          'title': 'Processing',
          'subtitle': 'Your request is being processed',
          'icon': Icons.hourglass_empty,
        };
      case 'failed':
        return {
          'title': 'Submission Failed',
          'subtitle': 'Please try again or contact support',
          'icon': Icons.error_outline,
        };
      default:
        return {
          'title': 'Leave Request',
          'subtitle': 'Request details',
          'icon': Icons.description_outlined,
        };
    }
  }

  Map<String, dynamic> _getApprovalStatusData(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return {'icon': Icons.check};
      case 'rejected':
        return {'icon': Icons.close};
      case 'pending':
        return {'icon': Icons.schedule};
      default:
        return {'icon': Icons.help_outline};
    }
  }

  IconData _getLeaveTypeIcon(String leaveType) {
    switch (leaveType.toLowerCase()) {
      case 'annual': return Icons.beach_access_outlined;
      case 'sick': return Icons.medical_services_outlined;
      case 'casual': return Icons.coffee_outlined;
      case 'maternity': return Icons.family_restroom_outlined;
      case 'paternity': return Icons.child_care_outlined;
      case 'unpaid': return Icons.money_off_outlined;
      default: return Icons.work_outline;
    }
  }

  IconData _getFileIcon(String? extension) {
    switch (extension?.toLowerCase()) {
      case 'pdf': return Icons.picture_as_pdf_outlined;
      case 'doc': case 'docx': return Icons.description_outlined;
      case 'jpg': case 'jpeg': case 'png': return Icons.image_outlined;
      default: return Icons.insert_drive_file_outlined;
    }
  }

  String _formatDate(DateTime date) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _getReadableFileSize(String sizeString) {
    try {
      final size = int.tryParse(sizeString) ?? 0;
      return SupabaseStorageService.getFileSizeReadable(size);
    } catch (e) {
      return sizeString;
    }
  }

  bool _canApprove(LeaveRequest request, Employee employee) {
    if (employee.role == 'supervisor') {
      return request.supervisorApproval == 'pending';
    } else if (employee.role == 'hod') {
      return request.supervisorApproval == 'approved' && request.hodApproval == 'pending';
    }
    return false;
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved': return Color(0xFF10B981);
      case 'rejected': return Color(0xFFEF4444);
      case 'cancelled': return Color(0xFF6B7280);
      case 'processing': return Color(0xFFF59E0B);
      case 'failed': return Color(0xFFDC2626);
      default: return Color(0xFF3B82F6);
    }
  }

  Color _getApprovalStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved': return Color(0xFF10B981);
      case 'rejected': return Color(0xFFEF4444);
      case 'pending': return Color(0xFFF59E0B);
      default: return Color(0xFF6B7280);
    }
  }

  void _showCancelDialog(BuildContext context, LeaveRequest request) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          insetPadding: EdgeInsets.all(20),
          child: Container(
            padding: EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Color(0xFFFEE2E2).withOpacity(0.3),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.warning_amber_rounded, 
                            color: Color(0xFFEF4444), size: 40),
                ),
                SizedBox(height: 20),
                Text(
                  'Cancel Leave Request?',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B),
                    letterSpacing: -0.5,
                  ),
                ),
                SizedBox(height: 12),
                Text(
                  'Are you sure you want to cancel this leave request? This action cannot be undone.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    color: Color(0xFF64748B),
                    height: 1.5,
                  ),
                ),
                SizedBox(height: 28),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          side: BorderSide(color: Color(0xFFE2E8F0)),
                        ),
                        child: Text(
                          'Keep Request',
                          style: TextStyle(
                            color: Color(0xFF64748B),
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          try {
                            final cancelledRequest = request.cancel();
                            await LeaveService.updateLeaveRequest(cancelledRequest);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Leave request cancelled successfully'),
                                backgroundColor: Color(0xFF10B981),
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            );
                            Navigator.pop(context);
                            Navigator.pop(context);
                          } catch (e) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Failed to cancel: $e'),
                                backgroundColor: Color(0xFFEF4444),
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Color(0xFFEF4444),
                          padding: EdgeInsets.symmetric(vertical: 16),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          'Cancel Request',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}